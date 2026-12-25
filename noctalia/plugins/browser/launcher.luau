local helper = noctalia.pluginDir() .. "/browser.py"

function onQuery(text)
    local started = noctalia.runAsync({"python3", helper, "search", text}, function(result)
        local rows = noctalia.json.decode(result.stdout)
        launcher.setResults(text, rows or {{id="error", title="Browser search failed", subtitle="Run browser.py from a terminal for diagnostics"}})
    end)
    if not started then
        launcher.setResults(text, {{id="error", title="Could not start Python 3"}})
    end
end

function onActivate(id)
    if id == "error" then return end
    noctalia.runAsync({"python3", helper, "open", id}, function(result)
        if result.stdout ~= "ok\n" then
            noctalia.notify("Browser", "Could not open result. Refresh the search and check the browser.")
        end
    end)
end
