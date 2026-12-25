--!strict
-- Extra places to try when an asset only downloads from the game it was made for.
local PlaceList = {}

local places: { [number]: boolean } = {}

function PlaceList.get(): { number }
	local list = {}
	for id in places do
		table.insert(list, id)
	end
	return list
end

function PlaceList.has(id: number): boolean
	return places[id] == true
end

function PlaceList.add(id: number)
	places[id] = true
end

function PlaceList.remove(id: number)
	places[id] = nil
end

return PlaceList
