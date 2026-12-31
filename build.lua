#!/usr/bin/env texlua

-- Identify the bundle and module
bundle = ""
module = "unicode-data"

-- Non-standard installation
installfiles = {"*.def", "*.tex", "*.txt"}

-- Nothing to typeset or unpack
sourcefiles  = installfiles
textfiles    = {"*.md"}
typesetfiles = { }
unpackfiles  = { }

-- Testing
checkformat  = "tex"
checkengines = {"xetex", "luatex"}
stdengine    = "xetex"

-- Non-standard installation root
tdsroot = "generic"

-- Release a TDS-style zip
packtdszip  = true

-- Tagging
tagfiles = {"load-unicode-*.tex"}
function update_tag(file,content,tagname,tagdate)
  return string.gsub(content,
    "v%d%.%d.? %(%d%d%d%d%-%d%d%-%d%d%)",
    tagname .. " (" .. tagdate .. ")")
end

function tag_hook(tagname)
  os.execute('git commit -a -m "Step release tag"')
  os.execute('git tag -a -m "" ' .. tagname)
end

-- Pull the latest Unicode data
local function join(...)
  return table.concat({...}, package.config:sub(1, 1))
end

local url = "https://www.unicode.org/Public/latest/ucd/UCD.zip"

target_list.update = {
  desc = "Pulls the latest Unicode data",
}

function target_list.update.func()
  -- Download the latest Unicode data zip.
  mkdir(builddir)
  shell(table.concat({
    curlexe,
    "--silent", "--show-error",  -- Suppress output except for errors
    "--location",  -- Follow redirects
    "--output", join(builddir, "UCD.zip"),
    url,
  }, " "))

  -- For each file already present in the repo, update it with the latest
  -- version from the zip we just downloaded.
  local zipfile = zip.open(join(builddir, "UCD.zip"))
  for _, file in ipairs(filelist(sourcefiledir, "*.txt")) do
    -- Skip the explictly versioned files.
    if file:match("%d+%.txt$") then
      goto continue
    end

    -- Get the contents of the file from the zip.
    local source = zipfile:open(file)
    for _, dir in ipairs { "auxiliary", "emoji", "extracted" } do
      source = source or zipfile:open(join(dir, file))
      if source then break end
    end
    local data = source:read("*a")
    source:close()

    -- Write the contents to the file in the source directory.
    local target = io.open(join(sourcefiledir, file), "w")
    target:write(data)
    target:close()

    ::continue::
  end
  zipfile:close()

  return 0
end

-- Find and run the build system
kpse.set_program_name("texlua", "l3build")
if not release_date then
  dofile(kpse.lookup("l3build.lua"))
end
