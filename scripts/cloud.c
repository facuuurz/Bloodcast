// Single producer, single reader. No host, proxy, file or command supplied by settings.
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <stdatomic.h>
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <wincred.h>
#include <winhttp.h>
#else
#include <pthread.h>
#include <curl/curl.h>
#include <dlfcn.h>
#ifndef BC_NO_VAULT
#include <libsecret/secret.h>
#endif
#endif

enum { NETWORK=-1, TIMEOUT=-2, LIMIT=-3, MISSING=-4, CANCEL=-5, INVALID=-6,
       STORED=-7, TEMP=-8, REMOVED=-9, LOCKED=-10, END=-11, BUSY=-12 };
enum { GET_MODELS, GENERATE, SAVE, SESSION, DELETE_KEY };
enum { MAX_KEY=2048, MAX_BODY=2097152 };
static const char *hosts[]={"api.openai.com","api.anthropic.com","generativelanguage.googleapis.com"};
static const char *headers[]={"Authorization: Bearer ","x-api-key: ","x-goog-api-key: "};
static char memory[3][MAX_KEY+1];
static int suppressed[3];
// A cancelled synchronous OS call may take time to unwind. Limit outstanding
// threads, and serialize only access to the keyring and session overrides.
static atomic_int active, vault_busy;
typedef struct {
    int p, op, timeout;
    char path[1024], payload[196609], auth[MAX_KEY+64];
    atomic_int stop, result, refs;
    atomic_size_t written;
    size_t read;
    unsigned char data[MAX_BODY];
} Job;

static void wipe(void *p,size_t n){
    volatile unsigned char *b=p;
    while(n--) *b++=0;
}
static int valid(const char *s){
    size_t n=strlen(s);
    if(n<8 || n>MAX_KEY) return 0;
    for(size_t i=0;i<n;i++) if(s[i]<33 || s[i]>126) return 0;
    return 1;
}

#ifdef _WIN32
static int vault(int p,int op,char *key){
    char name[100];
    snprintf(name,sizeof name,"Bloodcast/AI/%s",hosts[p]);
    if(op==DELETE_KEY) return CredDeleteA(name,CRED_TYPE_GENERIC,0) || GetLastError()==ERROR_NOT_FOUND;
    if(op==SAVE){
        CREDENTIALA c={0};
        c.Type=CRED_TYPE_GENERIC;
        c.TargetName=name;
        c.UserName="Bloodcast";
        c.CredentialBlob=(BYTE*)key;
        c.CredentialBlobSize=(DWORD)strlen(key);
        c.Persist=CRED_PERSIST_LOCAL_MACHINE;
        return CredWriteA(&c,0);
    }
    PCREDENTIALA c=NULL;
    if(!CredReadA(name,CRED_TYPE_GENERIC,0,&c)) return 0;
    if(c->CredentialBlobSize<=MAX_KEY) memcpy(key,c->CredentialBlob,c->CredentialBlobSize);
    wipe(c->CredentialBlob,c->CredentialBlobSize);
    CredFree(c);
    return valid(key);
}
#elif defined(BC_NO_VAULT)
static int vault(int p,int op,char *key){ (void)p;(void)op;(void)key;return 0; }
#else
// Keep libsecret optional on minimal desktops. Leave the GType module loaded.
static int vault(int p,int op,char *key){
    static void *lib;
    static const SecretSchema schema={ "org.bloodcast.AI", SECRET_SCHEMA_NONE,
        { {"host",SECRET_SCHEMA_ATTRIBUTE_STRING},{NULL,0} } };
    if(!lib) lib=dlopen("libsecret-1.so.0",RTLD_NOW|RTLD_LOCAL);
    if(!lib) return 0;
#define FUNC(x) __typeof__(&x) x##_fn=dlsym(lib,#x); if(!x##_fn) return 0
    FUNC(secret_password_lookup_sync);
    FUNC(secret_password_free);
    FUNC(secret_password_store_sync);
    FUNC(secret_password_clear_sync);
#undef FUNC
    if(op==DELETE_KEY) return secret_password_clear_sync_fn(&schema,NULL,NULL,"host",hosts[p],NULL);
    if(op==SAVE) return secret_password_store_sync_fn(&schema,SECRET_COLLECTION_DEFAULT,
        "Bloodcast AI",key,NULL,NULL,"host",hosts[p],NULL);
    char *value=secret_password_lookup_sync_fn(&schema,NULL,NULL,"host",hosts[p],NULL);
    if(!value) return 0;
    if(valid(value)) strcpy(key,value);
    secret_password_free_fn(value);
    return valid(key);
}
#endif

static int append(Job *j,const void *data,size_t n){
    size_t pos=atomic_load(&j->written);
    if(j->stop || n>MAX_BODY-pos) return 0;
    memcpy(j->data+pos,data,n);
    atomic_store(&j->written,pos+n);
    return 1;
}

#ifndef _WIN32
static size_t check_status(char *line,size_t size,size_t count,void *ctx){
    size_t n=size*count;
    (void)ctx;
    if(n>=12 && !memcmp(line,"HTTP/",5)){
        const char *space=memchr(line,32,n);
        if(!space || (size_t)(line+n-space)<4 || (space[1]!='1' && memcmp(space+1,"200",3))) return 0;
    }
    return n;
}
static size_t receive(char *data,size_t size,size_t count,void *ctx){
    Job *j=ctx;
    size_t n=size*count;
    return append(j,data,n)?n:0;
}
static int progress(void *ctx,curl_off_t a,curl_off_t b,curl_off_t c,curl_off_t d){
    (void)a;(void)b;(void)c;(void)d;
    return ((Job*)ctx)->stop;
}
static int exchange(Job *j){
    CURL *c=curl_easy_init();
    if(!c) return NETWORK;
    char url[1200];
    snprintf(url,sizeof url,"https://%s%s",hosts[j->p],j->path);
    struct curl_slist *h=NULL;
    int result=NETWORK;
#define ADD(s) do {struct curl_slist *next=curl_slist_append(h,s);if(!next) goto done;h=next;}while(0)
    ADD(j->auth);
    ADD("Content-Type: application/json");
    if(j->p==1) ADD("anthropic-version: 2023-06-01");
#define SET(k,v) if(curl_easy_setopt(c,CURLOPT_##k,v)!=CURLE_OK) goto done
    SET(URL,url);
    SET(PROXY,"");
    SET(FOLLOWLOCATION,0L);
    SET(SSL_VERIFYPEER,1L);
    SET(SSL_VERIFYHOST,2L);
    SET(NOSIGNAL,1L);
    SET(HTTPHEADER,h);
    SET(FAILONERROR,1L);
    SET(HEADERFUNCTION,check_status);
    SET(CONNECTTIMEOUT,10L);
    SET(TIMEOUT,(long)j->timeout);
    SET(WRITEFUNCTION,receive);
    SET(WRITEDATA,j);
    SET(XFERINFOFUNCTION,progress);
    SET(XFERINFODATA,j);
    SET(NOPROGRESS,0L);
    if(j->op==GENERATE){ SET(POSTFIELDS,j->payload); }
    if(!j->stop){
        CURLcode rc=curl_easy_perform(c);
        long status=0;
        curl_easy_getinfo(c,CURLINFO_RESPONSE_CODE,&status);
        if(status>=300) result=-(int)status;
        else if(rc==CURLE_OPERATION_TIMEDOUT) result=TIMEOUT;
        else if(rc==CURLE_WRITE_ERROR) result=LIMIT;
        else if(rc==CURLE_OK && status==200) result=END;
    }
done:
    curl_easy_cleanup(c);
    if(h) wipe(h->data,strlen(h->data));
    curl_slist_free_all(h);
    return result;
}
#else
static int exchange(Job *j){
    WCHAR host[100],path[1024],auth[MAX_KEY+64];
    MultiByteToWideChar(CP_UTF8,0,hosts[j->p],-1,host,100);
    MultiByteToWideChar(CP_UTF8,0,j->path,-1,path,1024);
    MultiByteToWideChar(CP_UTF8,0,j->auth,-1,auth,MAX_KEY+64);
    HINTERNET s=WinHttpOpen(L"Bloodcast",WINHTTP_ACCESS_TYPE_NO_PROXY,NULL,NULL,0), c=NULL,r=NULL;
    int result=NETWORK;
    DWORD policy=WINHTTP_OPTION_REDIRECT_POLICY_NEVER,status=0,size=sizeof status;
    DWORD n=(DWORD)strlen(j->payload);
    if(!s || !WinHttpSetTimeouts(s,10000,10000,10000,j->timeout*1000)) goto done;
    c=WinHttpConnect(s,host,443,0);
    if(!c) goto done;
    r=WinHttpOpenRequest(c,n?L"POST":L"GET",path,NULL,NULL,NULL,WINHTTP_FLAG_SECURE);
    if(!r || !WinHttpSetOption(r,WINHTTP_OPTION_REDIRECT_POLICY,&policy,sizeof policy)) goto done;
    if(!WinHttpAddRequestHeaders(r,L"Content-Type: application/json",-1,WINHTTP_ADDREQ_FLAG_ADD)) goto done;
    if(j->p==1 && !WinHttpAddRequestHeaders(r,L"anthropic-version: 2023-06-01",-1,WINHTTP_ADDREQ_FLAG_ADD)) goto done;
    if(j->stop || !WinHttpSendRequest(r,auth,-1,n?j->payload:NULL,n,n,0) || !WinHttpReceiveResponse(r,NULL)) goto done;
    if(!WinHttpQueryHeaders(r,WINHTTP_QUERY_STATUS_CODE|WINHTTP_QUERY_FLAG_NUMBER,NULL,&status,&size,NULL)) goto done;
    if(status!=200){ result=-(int)status;goto done; }
    while(!j->stop){
        char buf[8192];
        DWORD got=0;
        if(!WinHttpReadData(r,buf,sizeof buf,&got)) break;
        if(!got){ result=END;break; }
        if(!append(j,buf,got)){ result=LIMIT;break; }
    }
done:
    if(result==NETWORK && GetLastError()==ERROR_WINHTTP_TIMEOUT) result=TIMEOUT;
    if(r) WinHttpCloseHandle(r);
    if(c) WinHttpCloseHandle(c);
    if(s) WinHttpCloseHandle(s);
    wipe(auth,sizeof auth);
    return result;
}
#endif

static int prepare(Job *j){
    int p=j->p;
    if(j->op==DELETE_KEY){
        wipe(memory[p],sizeof memory[p]);
        suppressed[p]=1;
        return vault(p,DELETE_KEY,NULL)?REMOVED:LOCKED;
    }
    if(j->op>=SAVE){
        if(!valid(j->payload)) return INVALID;
        wipe(memory[p],sizeof memory[p]);
        if(j->op==SAVE && vault(p,SAVE,j->payload)){
            suppressed[p]=0;
            return STORED;
        }
        strcpy(memory[p],j->payload);
        return TEMP;
    }
    char key[MAX_KEY+1]={0};
    if(memory[p][0]) strcpy(key,memory[p]);
    else if(!suppressed[p]) vault(p,GET_MODELS,key);
    int result=MISSING;
    if(valid(key)){
        snprintf(j->auth,sizeof j->auth,"%s%s",headers[p],key);
        result=0;
    }
    wipe(key,sizeof key);
    return result;
}

static void release_job(Job *j){
    if(atomic_fetch_sub(&j->refs,1)!=1) return;
    wipe(j->data,j->written);
    free(j);
    atomic_fetch_sub(&active,1);
}

#ifdef _WIN32
static DWORD WINAPI worker(void *arg)
#else
static void *worker(void *arg)
#endif
{
    Job *j=arg;
    int rc=j->stop?CANCEL:prepare(j);
    atomic_store(&vault_busy,0);
    if(!rc) rc=j->stop?CANCEL:exchange(j);
    wipe(j->auth,sizeof j->auth);
    wipe(j->payload,sizeof j->payload);
    atomic_store(&j->result,rc);
    release_job(j);
    return 0;
}

uint64_t bc_start(uint32_t p,uint32_t op,const char *path,const char *payload,uint32_t timeout){
    if(p>=3 || op>DELETE_KEY || timeout<1 || timeout>300 || strlen(path)>=1024 ||
       strlen(payload)>196608 || (op==GET_MODELS && *payload) || (op==GENERATE && !*payload)) return 0;
    if(atomic_exchange(&vault_busy,1)) return 0;
    if(atomic_fetch_add(&active,1)>=3){
        atomic_fetch_sub(&active,1);
        atomic_store(&vault_busy,0);
        return 0;
    }
    Job *j=calloc(1,sizeof *j);
    if(j){
        j->refs=2;
        j->p=p;j->op=op;j->timeout=timeout;
        strcpy(j->path,path);strcpy(j->payload,payload);
#ifdef _WIN32
        HANDLE thread=CreateThread(NULL,0,worker,j,0,NULL);
        if(thread){CloseHandle(thread);return (uintptr_t)j;}
#else
        pthread_t thread;
        if(!pthread_create(&thread,NULL,worker,j)){pthread_detach(thread);return (uintptr_t)j;}
#endif
        wipe(j,sizeof *j);free(j);
    }
    atomic_fetch_sub(&active,1);
    atomic_store(&vault_busy,0);
    return 0;
}

// Negative return consumes the handle. Zero means the worker is still running.
int32_t bc_read(uint64_t handle,unsigned char *out,uint32_t capacity,int32_t stop){
    Job *j=(Job*)(uintptr_t)handle;
    if(stop){ j->stop=1;release_job(j);return CANCEL; }
    int rc=atomic_load(&j->result);
    size_t n=atomic_load(&j->written)-j->read;
    if(n && (!rc || rc==END)){
        if(n>capacity) n=capacity;
        memcpy(out,j->data+j->read,n);
        j->read+=n;
        return (int32_t)n;
    }
    if(!rc) return 0;
    release_job(j);
    return rc;
}
