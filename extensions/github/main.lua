-- Uses http_get, which only reaches the host granted in the manifest.

function search_repos(words)
  local body, status = http_get("https://api.github.com/search/repositories?per_page=12&q=" .. url_encode(words))
  if status ~= 200 then return "GitHub answered " .. status end
  local items = {}
  for i, repo in ipairs(json_decode(body).items) do
    items[i] = {
      title = repo.full_name,
      subtitle = repo.description or "",
      tag = "★ " .. repo.stargazers_count,
      open = repo.html_url,
      copy = repo.html_url,
    }
  end
  if #items == 0 then return { hint = "No repositories match" } end
  return { items = items }
end
