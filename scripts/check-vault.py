"""Check the OS vault under a disposable name. No network access or live credentials."""
import os
import secrets
import subprocess
import tempfile
from pathlib import Path

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp)
    # Keep every test isolated from Bloodcast's actual credential targets.
    source = Path("scripts/cloud.c").read_text()
    for host in ("api.openai.com", "api.anthropic.com", "generativelanguage.googleapis.com"):
        assert host in source
        source = source.replace(host, secrets.token_hex(16) + ".invalid")
    source += """
int main(void){
    char one[]="synthetic-first", two[]="synthetic-replacement";
    char readback[MAX_KEY+1]={0};
    if(!vault(0,SAVE,one)){
        puts("OS vault unavailable on runner. Verifying session-only fallback.");
        Job *j=calloc(1,sizeof *j);
        if(!j) return 1;
        j->op=SESSION;
        strcpy(j->payload,one);
        if(prepare(j)!=TEMP || strcmp(memory[0],one) || memory[1][0]) return 2;
        j->op=DELETE_KEY;
        prepare(j);
        free(j);
        return memory[0][0]!=0;
    }
    int ok=vault(0,GET_MODELS,readback) && !strcmp(readback,one);
    memset(readback,0,sizeof readback);
    ok=ok && !vault(1,GET_MODELS,readback);
    ok=ok && vault(0,SAVE,two);
    memset(readback,0,sizeof readback);
    ok=ok && vault(0,GET_MODELS,readback) && !strcmp(readback,two);
    int removed=vault(0,DELETE_KEY,NULL);
    memset(readback,0,sizeof readback);
    if(!ok || !removed || vault(0,GET_MODELS,readback)) return 3;
    puts("OS vault isolation, retrieval, replacement and deletion passed.");
    return 0;
}
"""
    unit = path / "vault.c"
    unit.write_text(source)
    exe = path / ("vault.exe" if os.name == "nt" else "vault")
    if os.name == "nt":
        flags = ["-ladvapi32", "-lwinhttp"]
    else:
        flags = subprocess.check_output(["pkg-config", "--cflags", "libsecret-1"], text=True).split()
        flags += ["-lcurl", "-ldl", "-pthread"]
    subprocess.run([os.environ.get("BLOOD_CC", "clang"), "-O2", unit, *flags, "-o", exe], check=True)
    subprocess.run([exe], timeout=30, check=True)
