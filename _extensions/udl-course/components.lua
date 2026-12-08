-- UDL Course Components
-- Semantic teaching components for engineering courses.
--
-- Usage in a .qmd file:
--
--   ::: {.definicio title="Procés"}
--   Un procés és una instància en execució d'un programa.
--   :::
--
-- Icons are custom SVG symbols (assets/icons.svg), not emoji — see
-- documentation/branding.md. IMPORTANT: this filter is format-aware.
-- Raw HTML (the <svg>/<details> used for the HTML output) is silently
-- DROPPED by Pandoc's LaTeX/PDF writer, so PDF output uses a plain
-- Pandoc Div with a bold label paragraph instead. Do not "simplify"
-- this to always emit raw HTML — that would make every PDF export
-- render with all component content invisible, with no error at all.

local components = {
  objectius     = { label = "Objectius d'Aprenentatge", icon = "objectius" },
  prerequisits  = { label = "Prerequisits",              icon = "prerequisits" },
  resultat      = { label = "Resultat d'Aprenentatge",   icon = "resultat" },
  definicio     = { label = "Definició",  icon = "definicio" },
  concepte      = { label = "Concepte",   icon = "concepte" },
  exemple       = { label = "Exemple",    icon = "exemple" },
  laboratori    = { label = "Laboratori (Lab)",        icon = "laboratori" },
  exercici      = { label = "Exercici",                icon = "exercici" },
  exerciciprog  = { label = "Exercici de Programació",  icon = "exerciciprog" },
  repte         = { label = "Repte",                    icon = "repte" },
  reflexio      = { label = "Reflexió",                 icon = "reflexio" },
  pista         = { label = "Pista",                    icon = "pista" },
  examtip       = { label = "Pista d'Examen",  icon = "examtip" },
  errorcomu     = { label = "Error Comú",       icon = "errorcomu" },
  bonapractica  = { label = "Bona Pràctica",    icon = "bonapractica" },
  solucio       = { label = "Solució",          icon = "solucio" },
  resum         = { label = "Resum",                   icon = "resum" },
  lectures      = { label = "Lectura Addicional",       icon = "lectures" },
  programari    = { label = "Programari Necessari",     icon = "programari" },
  lliurament    = { label = "Lliurament",               icon = "lliurament" },
  rubrica       = { label = "Rúbrica",                  icon = "rubrica" },
}

local function icon_svg(name)
  -- Use a project-relative path (via quarto.project.offset), not a domain-
  -- absolute "/assets/..." path. Domain-absolute paths break whenever the
  -- rendered site is served from a subpath (e.g. a GitHub Pages project
  -- site, or an output-dir nested under the repo root) rather than the
  -- domain root, because the browser resolves a leading "/" against the
  -- domain, not the project. quarto.project.offset gives the correct
  -- relative distance from *this* document back to the project root, so
  -- the resulting href is correct no matter how deep the page is nested
  -- or what base path the site is deployed under.
  local offset = quarto.project.offset or "."
  return '<svg class="udl-icon" aria-hidden="true"><use href="' .. offset .. '/assets/icons.svg#icon-' .. name .. '"></use></svg>'
end

local function label_text(spec, title)
  local t = spec.label
  if title and title ~= "" then t = t .. " — " .. title end
  return t
end

function Div(el)
  for key, spec in pairs(components) do
    if el.classes:includes(key) then
      local title = el.attributes["title"]

      if quarto.doc.is_format("pdf") or quarto.doc.is_format("latex") then
        -- PDF/LaTeX: no raw HTML, no collapsibility (static medium) —
        -- a bold label paragraph prepended to the original content.
        local heading = pandoc.Para({ pandoc.Strong({ pandoc.Str(label_text(spec, title)) }) })
        el.content:insert(1, heading)
        return el
      end

      -- HTML: full treatment with the custom icon.
      local heading_html = icon_svg(spec.icon) .. '<span>' .. label_text(spec, title) .. '</span>'

      if el.attributes["collapse"] == "true" then
        local open_tag = pandoc.RawBlock("html",
          '<details class="udl-component udl-' .. key .. '">' ..
          '<summary class="udl-component-title">' .. heading_html .. '</summary>' ..
          '<div class="udl-component-body">')
        local close_tag = pandoc.RawBlock("html", "</div></details>")
        local blocks = pandoc.Blocks({})
        blocks:insert(open_tag)
        for _, b in ipairs(el.content) do blocks:insert(b) end
        blocks:insert(close_tag)
        return blocks
      end

      local heading = pandoc.RawBlock("html",
        '<div class="udl-component-title">' .. heading_html .. '</div>')
      el.content:insert(1, heading)
      el.classes:insert("udl-component")
      el.classes:insert("udl-" .. key)
      return el
    end
  end
  return el
end

-- Filename header for fenced code blocks written as ```{.c filename="x.c"}
-- HTML gets a styled header bar; PDF gets a plain caption line (raw
-- HTML would otherwise vanish here too).
function CodeBlock(el)
  local filename = el.attributes["filename"]
  if filename and filename ~= "" then
    if quarto.doc.is_format("pdf") or quarto.doc.is_format("latex") then
      local caption = pandoc.Para({ pandoc.Emph({ pandoc.Str(filename) }) })
      return { caption, el }
    end
    local header = pandoc.Div(
      { pandoc.Plain({ pandoc.Str(filename) }) },
      pandoc.Attr("", { "udl-code-filename" })
    )
    return pandoc.Div({ header, el }, pandoc.Attr("", { "udl-code-block" }))
  end
  return el
end

-- Inline .cast data for AsciinemaPlayer demos so slides work both on the web
-- and when opened locally without CORS errors.
local embedded_casts = {}

local function file_exists(path)
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

local function read_cast_file(path)
  local f = io.open(path, "r")
  if f then
    local c = f:read("*a")
    f:close()
    return c
  end
  local basename = path:match("([^/\\]+%.cast)$")
  if basename then
    local candidates = {
      path,
      "cast/" .. basename,
      "cast/01/" .. basename,
      "cast/06/" .. basename,
      "cast/07/" .. basename
    }
    for _, cand in ipairs(candidates) do
      local f2 = io.open(cand, "r")
      if f2 then
        local c2 = f2:read("*a")
        f2:close()
        return c2
      end
    end
  end
  return nil
end

function RawBlock(el)
  if el.format == "html" and el.text:find("AsciinemaPlayer%.create") then
    for path in el.text:gmatch("AsciinemaPlayer%.create%s*%(%s*['\"]([^'\"]+%.cast)['\"]") do
      if not embedded_casts[path] then
        local data = read_cast_file(path)
        if data then
          embedded_casts[path] = data
        end
      end
    end
  end
  return el
end

-- Attach reusable study tools and Reveal.js continuous notes view via external
-- JS dependencies (scripts/slides-notes-early.js, scripts/slides-notes.js,
-- scripts/study-tools.js) rather than embedding JavaScript in Lua.
function Pandoc(doc)
  if quarto.doc.is_format("revealjs") then
    local offset = quarto.project.offset or "."
    local home_href = offset .. "/index.html"
    local project_dir = quarto.project.directory or "."

    local optional_attrs = ""
    if file_exists(project_dir .. "/course-info/guia-estudi.qmd") then
      optional_attrs = optional_attrs .. ' data-guia-href="' .. offset .. '/course-info/guia-estudi.html"'
    end
    if file_exists(project_dir .. "/course-info/entrenament-interactiu.qmd") then
      optional_attrs = optional_attrs .. ' data-lab-href="' .. offset .. '/course-info/entrenament-interactiu.html"'
    end

    if next(embedded_casts) ~= nil then
      local cast_lines = {
        "<script>",
        "window.__UDL_CASTS = window.__UDL_CASTS || {};"
      }
      for p, d in pairs(embedded_casts) do
        local safe_data = pandoc.json.encode(d):gsub("<(/%s*script)", "<\\/%1")
        table.insert(cast_lines, "window.__UDL_CASTS[" .. pandoc.json.encode(p) .. "] = " .. safe_data .. ";")
      end
      table.insert(cast_lines, "</script>")
      quarto.doc.include_text("in-header", table.concat(cast_lines, "\n"))
    end
    embedded_casts = {}

    quarto.doc.add_html_dependency({
      name = "udl-slides-notes-early",
      version = "1.0.0",
      scripts = {
        { path = "scripts/slides-notes-early.js", afterBody = false }
      }
    })

    local slide_shell = [[
<div id="udl-slide-ruler" aria-hidden="true"></div>
<header id="udl-study-header" role="banner" aria-label="Barra d'estudi i navegació del tema" data-home-href="]] .. home_href .. [["]] .. optional_attrs .. [[>
  <div class="udl-sh-left">
    <a class="udl-sh-home" href="]] .. home_href .. [[" title="Torna a la pàgina principal del curs">← Curs</a>
    <button type="button" id="udl-sh-toc-btn" class="udl-sh-btn" aria-expanded="false" title="Mostra o amaga l'índex d'apartats del tema">Índex</button>
  </div>

  <div class="udl-sh-center" id="udl-sh-search-wrap">
    <input type="search" id="udl-notes-search" placeholder="Cerca concepte, funció o codi...  (tecla /)" aria-label="Cerca en aquest tema">
    <button type="button" id="udl-sh-favfilter" class="udl-sh-btn" title="Mostra només els apartats que has seleccionat per al teu resum">Resum (0)</button>
    <span class="udl-sh-count" id="udl-nf-count"></span>
  </div>

  <div class="udl-sh-right">
    <div class="udl-sh-seg" role="group" aria-label="Format d'estudi">
      <button type="button" id="udl-st-notesview" title="Format d'apunts continus amb índex lateral, cerca i vídeos actius">Apunts</button>
      <button type="button" id="udl-st-slidesview" title="Format de presentació de diapositives de classe">Diapos</button>
    </div>
    <button type="button" id="udl-st-sols" class="udl-sh-btn" title="Oculta temporalment les solucions dels exercicis per practicar abans de comprovar-les">Practica</button>
    <div class="udl-sh-menu">
      <button type="button" id="udl-sh-prefs-btn" class="udl-sh-btn" aria-expanded="false" aria-controls="udl-sh-prefs" title="Opcions de lectura, concentració i accessibilitat">Preferències</button>
      <div id="udl-sh-prefs" role="dialog" aria-label="Preferències de lectura" hidden>
        <div class="udl-shp-title">Visualització</div>
        <button type="button" id="udl-st-nofrag" class="udl-shp-btn" title="Mostra tots els passos de cada diapositiva sense animacions incrementals">Tot visible</button>
        <button type="button" id="udl-st-profnotes" class="udl-shp-btn" title="Mostra o oculta les notes i resolucions ampliades del professorat">Notes</button>
        <button type="button" id="udl-st-dark" class="udl-shp-btn" title="Canvia entre tema clar i tema fosc">Tema</button>
        <div class="udl-shp-title">Lectura</div>
        <button type="button" id="udl-st-easy" class="udl-shp-btn" title="Tipografia d'alta llegibilitat, també als títols, i interlineat ampli">Lectura fàcil</button>
        <label class="udl-shp-row">Tipus de lletra
          <select id="udl-st-font">
            <option value="default">Estàndard</option>
            <option value="atkinson">Atkinson Hyperlegible</option>
            <option value="lexend">Lexend</option>
            <option value="opendyslexic">OpenDyslexic</option>
          </select>
        </label>
        <button type="button" id="udl-st-ruler" class="udl-shp-btn" title="Guia horitzontal o màscara per seguir línies de codi i taules; també segueix el focus del teclat">Guia de lectura</button>
        <div class="udl-shp-title">Concentració i estudi</div>
        <button type="button" id="udl-st-focus" class="udl-shp-btn" title="Amaga la barra i l'índex per centrar-te en el text, dins la finestra actual">Mode concentració</button>
        <button type="button" id="udl-st-tts" class="udl-shp-btn" title="Llegeix en veu alta el text seleccionat o l'apartat actual">Escolta l'apartat</button>
        <button type="button" id="udl-st-print" class="udl-shp-btn" title="Imprimeix o desa en PDF amb format continu d'apunts (o només el teu resum si tens el filtre actiu)">Desa en PDF</button>
      </div>
    </div>
  </div>
</header>

<div id="udl-focus-exit" hidden>
  <span id="udl-focus-where">Mode concentració</span>
  <button type="button" id="udl-focus-exit-btn">Restaura vista normal</button>
</div>
<div id="udl-live" role="status" aria-live="polite" style="position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;"></div>

<aside id="udl-toc-drawer" aria-label="Índex d'apartats del tema" hidden>
  <div class="udl-toc-head">
    <strong>Índex del tema</strong>
    <button type="button" id="udl-toc-close" aria-label="Tanca l'índex">✕</button>
  </div>
  <div id="udl-done-bar-wrap" aria-hidden="true"><div id="udl-done-bar"></div></div>
  <div id="udl-toc-list" class="udl-toc-list"></div>
</aside>
]]
    quarto.doc.include_text("after-body", slide_shell)

    quarto.doc.add_html_dependency({
      name = "udl-slides-notes",
      version = "1.0.0",
      scripts = {
        { path = "scripts/slides-notes.js", afterBody = true }
      }
    })
  elseif quarto.doc.is_format("html") then
    quarto.doc.include_file("after-body", quarto.utils.resolve_path("partials/study-tools.html"))
    quarto.doc.add_html_dependency({
      name = "udl-study-tools",
      version = "1.0.0",
      scripts = {
        { path = "scripts/study-tools.js", afterBody = true }
      }
    })
  end
  return doc
end
