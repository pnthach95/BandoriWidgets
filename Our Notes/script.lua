--#region Type Definitions

---@class FetchResponse
---@field ok boolean
---@field text fun(): string

---@class (exact) Event
---@field id integer
---@field name table<integer, string>
---@field type integer
---@field startAt integer
---@field endAt integer
---@field logo string

---@class EventEffect
---@field memberCardId integer|nil
---@field bandId integer|nil
---@field cardType integer|nil
---@field rankEffects table<integer, integer>

---@class EventMemberCard
---@field id integer
---@field name table<integer, string>
---@field subtitle table<integer, string>
---@field attribute integer
---@field character integer

---@class EventSupportCard
---@field id integer
---@field name table<integer, string>
---@field subtitle table<integer, string>
---@field attribute integer
---@field characters integer[]

---@class EventDetailRefs
---@field supportCards table<integer, EventSupportCard>
---@field memberCards table<integer, EventMemberCard>

---@class (exact) EventDetail
---@field effects table<integer, EventEffect>
---@field refs EventDetailRefs

---@class (exact) Version
---@field major integer
---@field minor integer
--#endregion

local meter = require("meter")
local fetch = require("fetch")
local glass = require("glass")
local tooltip = require("tooltip")
local eventsURL = "https://bdon.yatta.moe/Resources/en/MasterParsed/events.json"
local detailEventURL = "https://bdon.yatta.moe/Resources/en/MasterParsed/events/"
local github = "https://api.github.com/repos/pnthach95/BandoriWidgets/releases/latest"
local eventTypeName = {
  [1] = "Challenge Live",
  [2] = "Trial Live",
  [3] = ""
}
local displayLanguage = {
  [0] = "ja",
  [1] = "en",
  [2] = "zh-Hant",
  [3] = "zh-Hans",
  [4] = "ko"
}

local memberCards

if true then
  glass( rain.hwnd, { effect  = 'acrylic', corners = 'round' })
end

--- Meter callback event. Create and destroy tooltips.
local activeTT
local function mouseevent(self, event)
  local index = self.name:sub(-1)
  local card  = self.name:find("MeterMemberCard")
  local band  = self.name:find("MeterBand")

  local varName
  if card then
    varName = "memberCardId".. index .."Bonus"
  elseif band then
    varName = "bandId".. index .."Bonus"
  else
    varName = "cardType".. index .."Bonus"
  end

	if event.type == 'over' then
		activeTT = tooltip( rain:var(varName), {
			title           = card and "ℹ️ ".. rain:var("memberCardId".. index .."Title") or nil,
			backdrop        = 'acrylic',
			backdropCorner  = 'round',
			dark            = true,
			fadeDuration    = 200,
			backgroundColor = 0x00000080,
		})

	else
		activeTT:destroy()
	end
end

---Convert string to slug
---@param str string
---@return string
local function toSlug(str)
  local a = string.gsub(string.gsub(str,"[^ A-Za-z]",""),"[ ]+","-")
  return a
end

---table.contains
---@param table table
---@param element integer
---@return boolean
function table.contains(table, element)
  for _, value in pairs(table) do
    if value == element then
      return true
    end
  end
  return false
end

---Convert attribute number to string
---@param type integer
---@return string
local function attributeName(type)
  if type == 1 then
    return "Ruby"
  elseif type == 2 then
    return "Azure"
  elseif type == 3 then
    return "Jade"
  elseif type == 4 then
    return "Amber"
  end
  return "Violet"
end

---Convert band number to string
---@param name integer
---@return string
local function bandName(name)
  if name == 1 then
    return "MyGO!!!!!"
  elseif name == 2 then
    return "Ave Mujica"
  elseif name == 3 then
    return "Mugendai MewType"
  elseif name == 4 then
    return "millsage"
  elseif name == 5 then
    return "Ikka Dumb Rock!"
  end
  return tostring(name)
end

---Parse version to table
---@param v string | number
---@return Version
local function parseVersion(v)
  v = tostring(v)
  local major, minor = v:match("(%d+)%.(%d+)")
  return {
    major = tonumber(major) or 0,
    minor = tonumber(minor) or 0
  }
end

function rain:init()
  ---@type integer
  local lang = rain:var("DisplayLang")
  ---@type FetchResponse
  local response = fetch(eventsURL)

  if response.ok then
      ---@type table<"items", table<string, Event>>
    local events = response:json()
    if not events then
      error('Failed to get data')
    else
      local currentEventId = "0"
      local lastEventId = "0"
      local currentTime = os.time()
      for i, v in pairs(events.items) do
        if (currentTime >= v.startAt and currentTime <= v.endAt) then
          currentEventId = i
        end
        if tonumber(i, 10) > tonumber(lastEventId, 10) then
          lastEventId = i
        end
      end
      if (currentEventId == "0") then
        currentEventId = lastEventId
      end
      local logoImg = events.items[currentEventId].logo
      local bgImg = string.gsub(string.gsub(logoImg,'logo', 'top'), 'Logo', 'Top')
      local startAt = events.items[currentEventId].startAt
      local endAt = events.items[currentEventId].endAt
      local eventType = events.items[currentEventId].type
      local name = events.items[currentEventId].name[lang + 1]
      rain:var("eventName", name)
      rain:var("logoImg", logoImg)
      rain:var("bgImg", bgImg)
      rain:var("eventId", currentEventId..'/'..toSlug(events.items[currentEventId].name[2]))
      rain:var("startAt", startAt)
      rain:var("endAt", endAt)
      rain:var("displayLanguage", displayLanguage[lang])
      meter("MeterEventType"):text(eventTypeName[eventType] or eventType):update()

    ---@type FetchResponse
      local detailResponse = fetch(detailEventURL..currentEventId..'.json')
      if detailResponse.ok then
        ---@type EventDetail
        local detail = detailResponse:json()
        assert(detail, "Failed to get detail")
        ---@type EventDetail
        local effects = detail.effects
        local supportCards = detail.refs.supportCards
        memberCards = detail.refs.memberCards
        ---@type integer[]
        local memberCardIds = {}
        ---@type integer[]
        local memberCardBonus = {}
        ---@type integer[]
        local bandIds = {}
        ---@type integer[]
        local bandBonus = {}
        ---@type integer[]
        local cardTypes = {}
        ---@type integer[]
        local cardBonus = {}
        for _, v in ipairs(effects) do
          if v.memberCardId and not table.contains(memberCardIds, v.memberCardId) then
            table.insert(memberCardIds, v.memberCardId)
            table.insert(memberCardBonus, v.rankEffects[5])
          end
          if v.bandId and not table.contains(bandIds, v.bandId) then
            table.insert(bandIds, v.bandId)
            table.insert(bandBonus, v.rankEffects[5])
          end
          if v.cardType and not table.contains(cardTypes, v.cardType) then
            table.insert(cardTypes, v.cardType)
            table.insert(cardBonus, v.rankEffects[5])
          end
        end
        for _, v in pairs(supportCards) do
          rain:var("snapId", v.id)
          break
        end
        for i, v in ipairs(memberCardIds) do
          ---@type EventMemberCard|nil
          local memberCard = nil
          for _, vv in pairs(memberCards) do
            if vv.id == v then
              memberCard = vv
              break
            end
          end
          rain:var("memberCardId"..i, v)
          if (memberCard ~= nil)then
            rain:var("memberCardId"..i.."Title", memberCard.name[lang+1])
            rain:var("memberCardId"..i.."Bonus", memberCard.subtitle[lang+1]..": +"..(memberCardBonus[i]/100).."%")
          end
          meter("MeterMemberCardId".. i):event( 'over leave', mouseevent ):show()
          rain:bang("!CommandMeasure", "MemberCardImg"..i, "Update")
        end
        for i, v in ipairs(bandIds) do
          rain:var("bandId"..i, v)
          rain:var("bandId"..i.."Bonus", bandName(v).." +"..(bandBonus[i]/100).."%")
          meter("MeterBandId".. i):event( 'over leave', mouseevent ):show()
        end
        for i, v in ipairs(cardTypes) do
          rain:var("cardType"..i, v)
          rain:var("cardType"..i.."Bonus", attributeName(v).." +"..(cardBonus[i]/100).."%")
          meter("MeterCardType".. i):event( 'over leave', mouseevent ):show()
        end
      end
    end
  end

  ---@type FetchResponse
  local githubRes = fetch(github)
  if githubRes.ok then
    ---@type table<"tag_name", string>
    local gitResJson = githubRes:json()
    if not gitResJson then
      error('Failed to check version')
    else
      local gitVersion = parseVersion(gitResJson.tag_name)
      local currentVersion = parseVersion(rain:var("Version"))
      if gitVersion.major > currentVersion.major then
        rain:bang("!SetOption", "MeterDownloadImg", "Hidden", 0)
      elseif gitVersion.major == currentVersion.major then
        if gitVersion.minor > currentVersion.minor then
          rain:bang("!SetOption", "MeterDownloadImg", "Hidden", 0)
        end
      end
    end
  end
end
