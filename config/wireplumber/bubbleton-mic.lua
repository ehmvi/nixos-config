-- "Bubbleton Mic" est le micro par defaut tant que bubbleton l'alimente.
-- le noeud existe en permanence : sans bubbleton il ne donne que du silence. on
-- regarde donc ses liens entrants. sans lien, il sort des candidats et wireplumber
-- reprend le micro par defaut habituel.

local MIC = "bubbleton-mic"

local log = Log.open_topic ("s-bubbleton-mic")

local function is_fed (source)
  local mic = source:call ("get-object-manager", "node"):lookup {
    Constraint { "node.name", "=", MIC },
  }
  if not mic then
    return false
  end
  return source:call ("get-object-manager", "link"):lookup {
    Constraint { "link.input.node", "=", mic ["bound-id"] },
  } ~= nil
end

-- dernier etat vu : un lien supprime n'a plus de proprietes, on ne peut pas lui
-- demander s'il menait au micro.
local was_fed = false

SimpleEventHook {
  name = "bubbleton-mic/rescan",
  interests = {
    EventInterest {
      Constraint { "event.type", "c", "link-added", "link-removed" },
    },
  },
  execute = function (event)
    local source = event:get_source ()
    local fed = is_fed (source)
    if fed ~= was_fed then
      was_fed = fed
      source:call ("schedule-rescan", "default-nodes")
    end
  end
}:register ()

SimpleEventHook {
  name = "bubbleton-mic/select",
  before = {
    "default-nodes/find-selected-default-node",
    "default-nodes/find-stored-default-node",
    "default-nodes/find-best-default-node",
  },
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "select-default-node" },
      Constraint { "default-node.type", "=", "audio.source" },
    },
  },
  execute = function (event)
    local nodes = event:get_data ("available-nodes")
    nodes = nodes and nodes:parse ()
    if not nodes then
      return
    end

    local others, present = {}, false
    for _, props in ipairs (nodes) do
      if props ["node.name"] == MIC then
        present = true
      else
        table.insert (others, Json.Object (props))
      end
    end
    if not present then
      return
    end

    if is_fed (event:get_source ()) then
      log:info ("fed, selecting " .. MIC)
      -- au-dessus du choix de l'utilisateur (30000 + priorite du noeud)
      event:set_data ("selected-node-priority", 100000)
      event:set_data ("selected-node", MIC)
    else
      log:info ("not fed, ignoring " .. MIC)
      event:set_data ("available-nodes", Json.Array (others))
    end
  end
}:register ()
