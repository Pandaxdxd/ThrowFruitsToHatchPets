--!strict
-- Efeito visual do mar voxel ("Ondas LEGO") no cliente.
-- Grade de blocos LEGO com pinos (Studs) acompanhando a câmera ao longo do canal,
-- com ondas suaves em BulkMoveTo a 30 Hz, cristas de espuma nas bordas/ondas e cor
-- automática de cada área (Zones.List), sobre um leito contínuo sem frestas.
-- Contrato (AGENTS.md §5): não roda sozinho; o backend chama VoxelSea.Create(params).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))

local VoxelSea = {}

export type Params = {
	CanalHalfWidth: number?,
	Parent: Instance?,
	WaveAmplitude: number?,
	UpdateRate: number?,
	RowCount: number?,
}

export type Handle = {
	Destroy: () -> (),
}

type ZonePalette = {
	deep: Color3,
	mid: Color3,
	crest: Color3,
	foam: Color3,
	neonSurface: boolean,
	neonCrest: boolean,
}

local FOAM_WHITE = Color3.fromHex("#F0FBFF")
local LAVA_FOAM = Color3.fromHex("#FFCC80")
local NEON_FOAM = Color3.fromHex("#9CF6FF")
local COSMIC_FOAM = Color3.fromHex("#E8D5FF")

local function buildPalette(zone: Zones.Zone): ZonePalette
	local base = zone.WaterColor
	local deep = base:Lerp(Color3.new(0, 0, 0), 0.28)
	local foam = FOAM_WHITE
	local neonCrest = false

	if zone.Id == "volcano" then
		foam = LAVA_FOAM
		neonCrest = true
	elseif zone.Id == "neon" or zone.Id == "abyss" or zone.Id == "crystal" then
		foam = NEON_FOAM
		neonCrest = true
	elseif zone.Id == "cosmic" then
		foam = COSMIC_FOAM
		neonCrest = true
	end

	local crest = base:Lerp(foam, 0.36)
	return {
		deep = deep,
		mid = base,
		crest = crest,
		foam = base:Lerp(foam, 0.72),
		neonSurface = zone.WaterNeon == true,
		neonCrest = neonCrest or zone.WaterNeon == true,
	}
end

local function makeWaterPart(name: string, size: Vector3, color: Color3, neon: boolean, studs: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
	part.TopSurface = if studs and not neon then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.FrontSurface = Enum.SurfaceType.Smooth
	part.BackSurface = Enum.SurfaceType.Smooth
	part.LeftSurface = Enum.SurfaceType.Smooth
	part.RightSurface = Enum.SurfaceType.Smooth
	return part
end

function VoxelSea.Create(params: Params?): Handle
	local opts = params or {} :: Params
	local halfWidth = if type(opts.CanalHalfWidth) == "number"
		then opts.CanalHalfWidth
		else Zones.CanalHalfWidth
	local parentInstance: Instance = opts.Parent or Workspace
	local waveAmp = if type(opts.WaveAmplitude) == "number" then opts.WaveAmplitude else 0.55
	local updateRate = math.clamp(if type(opts.UpdateRate) == "number" then opts.UpdateRate else 30, 10, 30)
	local updateInterval = 1 / updateRate

	local waterY = Zones.WaterLevel
	local seaMaxZ = Zones.ShoreZ + 2 -- -58 (entra ligeiramente sob a praia)
	local seaMinZ = Zones.DockTipZ - (Zones.SeaEndDistance + 120)

	-- Paleta pré-calculada por zona (índice 1..#Zones.List)
	local palettes: { ZonePalette } = {}
	local zoneBounds: { { minD: number, maxD: number, order: number } } = {}
	for i, zone in Zones.List do
		palettes[i] = buildPalette(zone)
		zoneBounds[i] = {
			minD = zone.MinDistance,
			maxD = zone.MaxDistance,
			order = i,
		}
	end

	local function zoneIndexForZ(z: number): number
		local d = Zones.DockTipZ - z
		for i = #zoneBounds, 1, -1 do
			if d >= zoneBounds[i].minD then
				return i
			end
		end
		return 1
	end

	local container = Instance.new("Folder")
	container.Name = "VoxelSea"

	-- 1) Leito contínuo sem frestas ao longo de todo o canal (15 peças estáticas)
	-- Garante que nunca apareça fresta de céu entre os blocos de onda e mantém a cor da água no horizonte.
	local bedFolder = Instance.new("Folder")
	bedFolder.Name = "Underbed"
	bedFolder.Parent = container

	local bedWidth = halfWidth * 2 + 28
	local beachLen = seaMaxZ - Zones.DockTipZ
	if beachLen > 0 then
		local p0 = palettes[1]
		local beachBed =
			makeWaterPart("Bed_Beach", Vector3.new(bedWidth, 2.0, beachLen + 0.5), p0.deep, false, false)
		beachBed.CFrame = CFrame.new(0, waterY - 1.65, (seaMaxZ + Zones.DockTipZ) * 0.5)
		beachBed.Parent = bedFolder
	end

	for i, zone in Zones.List do
		local zStart = Zones.DockTipZ - zone.MinDistance
		local zEnd = if i == #Zones.List then seaMinZ else Zones.DockTipZ - zone.MaxDistance
		local len = zStart - zEnd
		if len > 0 then
			local pal = palettes[i]
			local bed = makeWaterPart(
				"Bed_" .. zone.Id,
				Vector3.new(bedWidth, 2.0, len + 0.5),
				pal.deep,
				pal.neonSurface,
				false
			)
			bed.CFrame = CFrame.new(0, waterY - 1.65, (zStart + zEnd) * 0.5)
			bed.Parent = bedFolder
		end
	end

	-- 2) Grade animada de blocos LEGO com pinos (<= 850 peças, muito abaixo do limite de 2.500)
	local cols = if halfWidth <= 75 then 12 else 16
	local rows = math.clamp(if type(opts.RowCount) == "number" then opts.RowCount else 52, 24, 64)
	local rowStep = 13
	local colStep = (halfWidth * 2 + 4) / cols
	local tileW = colStep - 0.16
	local tileL = rowStep - 0.16
	local tileH = 2.1
	local windowSpan = rows * rowStep

	local tilesFolder = Instance.new("Folder")
	tilesFolder.Name = "WaveTiles"
	tilesFolder.Parent = container

	local totalTiles = cols * rows
	local parts: { BasePart } = table.create(totalTiles)
	local cframes: { CFrame } = table.create(totalTiles)
	local colXs: { number } = table.create(cols)
	local colIsShore: { boolean } = table.create(cols)
	local lastState: { number } = table.create(totalTiles, -1)

	local leftEdge = -halfWidth - 2
	for c = 1, cols do
		local wx = leftEdge + (c - 0.5) * colStep
		colXs[c] = wx
		colIsShore[c] = (halfWidth - math.abs(wx)) < 11
	end

	local initialColor = palettes[1].mid
	local idx = 0
	for r = 1, rows do
		for c = 1, cols do
			idx += 1
			local part =
				makeWaterPart(`Tile_{r}_{c}`, Vector3.new(tileW, tileH, tileL), initialColor, false, true)
			part.Parent = tilesFolder
			parts[idx] = part
			cframes[idx] = CFrame.new(colXs[c], waterY - 1.05, Zones.DockTipZ - r * rowStep)
		end
	end

	container.Parent = parentInstance

	local elapsed = 0
	local accum = updateInterval -- atualiza já no primeiro quadro
	local destroyed = false

	local function stepSea(t: number)
		local camera = Workspace.CurrentCamera
		local focusZ = if camera then camera.CFrame.Position.Z - 140 else Zones.DockTipZ - 160
		local minCenter = seaMinZ + windowSpan * 0.5
		local maxCenter = seaMaxZ - windowSpan * 0.5
		local clampedCenter = if minCenter < maxCenter
			then math.clamp(focusZ, minCenter, maxCenter)
			else (seaMaxZ + seaMinZ) * 0.5

		-- Trava Z na grade de rowStep para as ondas não "escorregarem" quando a câmera anda
		local snappedZ = math.floor(clampedCenter / rowStep) * rowStep
		local startZ = snappedZ + windowSpan * 0.5 - rowStep * 0.5

		local n = 0
		for r = 1, rows do
			local wz = startZ - (r - 1) * rowStep
			local zIdx = zoneIndexForZ(wz)
			local pal = palettes[zIdx]
			local nearDockTip = wz > (Zones.DockTipZ - 8) and wz < (Zones.DockTipZ + 4)

			for c = 1, cols do
				n += 1
				local wx = colXs[c]
				local wave = math.sin(wz * 0.044 + t * 2.25 + math.cos(wx * 0.055) * 1.1) * 0.65
					+ math.cos(wx * 0.068 - t * 1.6 + wz * 0.02) * 0.35

				local yCenter = waterY - 1.02 + wave * waveAmp
				cframes[n] = CFrame.new(wx, yCenter, wz)

				-- Estado visual discreto (0=deep, 1=mid, 2=crest, 3=foam): só troca cor/material quando muda!
				local shoreWave = (colIsShore[c] or nearDockTip)
					and math.sin(t * 2.9 + wz * 0.08 + wx * 0.1) > 0.05
				local tone: number
				if shoreWave or wave > 0.72 then
					tone = 3
				elseif wave > 0.28 then
					tone = 2
				elseif wave > -0.22 then
					tone = 1
				else
					tone = 0
				end

				local stateKey = zIdx * 4 + tone
				if lastState[n] ~= stateKey then
					lastState[n] = stateKey
					local part = parts[n] :: Part
					if tone == 3 then
						part.Color = pal.foam
					elseif tone == 2 then
						part.Color = pal.crest
					elseif tone == 1 then
						part.Color = pal.mid
					else
						part.Color = pal.deep
					end

					local wantNeon = pal.neonSurface or (pal.neonCrest and tone == 3)
					local targetMat = if wantNeon then Enum.Material.Neon else Enum.Material.Plastic
					if part.Material ~= targetMat then
						part.Material = targetMat
						part.TopSurface = if wantNeon then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
					end
				end
			end
		end

		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end

	stepSea(0)

	local conn = RunService.RenderStepped:Connect(function(dt: number)
		if destroyed then
			return
		end
		elapsed += math.min(dt, 0.05)
		accum += dt
		if accum < updateInterval then
			return
		end
		accum = 0
		stepSea(elapsed)
	end)

	return {
		Destroy = function()
			if destroyed then
				return
			end
			destroyed = true
			conn:Disconnect()
			container:Destroy()
		end,
	}
end

return VoxelSea
