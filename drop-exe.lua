-- drop-exe.lua — limpieza agresiva de exportaciones de eXeLearning

local drop_classes = {
  "iDevice", "iDevice_wrapper", "iDevice_header", "iDevice_content",
  "iDevice_answers", "iDevice_feedbacks", "iDevice_solution",
  "emphasis", "emphasis0", "emphasis_parasabermasfpd",
  "emphasis_autoevaluacionfpd", "em_iDevice", "nodeDecoration",
  "exe-tooltip", "exe-tooltip-text", "js-hidden", "js-sr-av",
  "block", "activity", "exe-figure", "exe-image", "exe-fx",
  "titulo", "elemento_derecha", "elemento_centrado", "enlace_centrado"
}

local names = {}
for _, c in ipairs(drop_classes) do names[c] = true end

local function should_drop(classes)
  for _, c in ipairs(classes or {}) do
    if names[c] then return true end
  end
  return false
end

-- Elimina DIV pero conserva el contenido
function Div(el)
  if should_drop(el.classes) then
    return el.content
  end
  -- eliminar cualquier DIV genérico
  return el.content
end

-- Elimina SPAN siempre (solo conserva el contenido interno)
function Span(el)
  return el.content
end

-- Elimina imágenes por completo
function Image(el)
  return {}
end

-- Elimina enlaces <a> dejando solo el texto
function Link(el)
  return el.content
end

-- Elimina comentarios HTML
function RawBlock(el)
  if el.format == "html" and el.text:match("^%s*<!%-%-") then
    return {}
  end
  return el
end

function RawInline(el)
  if el.format == "html" and el.text:match("^%s*<!%-%-") then
    return {}
  end
  return el
end

-- Detectar si estamos en la sección de "Anexo.- Licencias de recursos"
local in_annex = false

function Header(el)
  if el.level == 1 and el.content and pandoc.utils.stringify(el.content):match("Anexo.*Licencias de recursos") then
    in_annex = true
    return {} -- no mostrar el encabezado
  end
  if in_annex then
    return {} -- ignorar cualquier otro encabezado dentro del anexo
  end
  return el
end

function Para(el)
  if in_annex then
    return {} -- eliminar párrafos dentro del anexo
  end
  return el
end

function BulletList(el)
  if in_annex then
    return {}
  end
  return el
end

function OrderedList(el)
  if in_annex then
    return {}
  end
  return el
end

function Table(el)
  if in_annex then
    return {}
  end
  return el
end
