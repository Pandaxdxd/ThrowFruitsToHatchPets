--!strict
-- Toca animações de ossos (Bone) guardadas em código, sem precisar publicar AnimationIds.
-- Dados: módulos como Shared/Animations/LeviataDivino (Bones, Moved, Clips). Não roda sozinho:
-- quem usa chama Play() para trocar de animação e Step(dt) a cada quadro.

type Frame = { [number]: CFrame }
type Clip = { Loop: boolean, Length: number, Times: { number }, Frames: { Frame } }

local BoneAnimator = {}
BoneAnimator.__index = BoneAnimator

export type Animator = typeof(setmetatable(
	{} :: {
		Current: string?,
		Time: number,
		_bones: { Bone },
		_clips: { [string]: Clip },
		_from: Frame,
		_pose: Frame,
		_fade: number,
		_fadeTime: number,
	},
	BoneAnimator
))

-- data.Clips em texto → CFrame de Transform de cada osso, já nos eixos de descanso do osso.
local function parseClip(raw: any, data: any, rest: { CFrame }, scale: number): Clip
	local count = #data.Bones
	local frames: { Frame } = {}
	for _, text in raw.Frames do
		local v = string.split(text, ",")
		local offsets: { [string]: Vector3 } = {}
		for m, name in data.Moved do
			local k = count * 3 + (m - 1) * 3
			offsets[name] = Vector3.new(
				tonumber(v[k + 1]) or 0,
				tonumber(v[k + 2]) or 0,
				tonumber(v[k + 3]) or 0
			) * (scale / 1000)
		end
		local frame: Frame = {}
		for i, name in data.Bones do
			local k = (i - 1) * 3
			local x = (tonumber(v[k + 1]) or 0) / 10000
			local y = (tonumber(v[k + 2]) or 0) / 10000
			local z = (tonumber(v[k + 3]) or 0) / 10000
			local w = math.sqrt(math.max(0, 1 - x * x - y * y - z * z))
			local offset = offsets[name] or Vector3.zero
			local turn = CFrame.new(offset.X, offset.Y, offset.Z, x, y, z, w)
			frame[i] = rest[i]:Inverse() * turn * rest[i]
		end
		table.insert(frames, frame)
	end
	return { Loop = raw.Loop, Length = raw.Length, Times = raw.Times, Frames = frames }
end

-- model: modelo com ossos na pose de descanso; data: módulo de animação; scale: tamanho do modelo em
-- relação ao original (sem isso, usa a escala do próprio Model).
function BoneAnimator.new(model: Model, data: any, scale: number?): Animator
	local root = model.PrimaryPart :: BasePart
	local byName: { [string]: Bone } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Bone") then
			byName[item.Name] = item
		end
	end
	local bones: { Bone } = {}
	local rest: { CFrame } = {}
	for i, name in data.Bones do
		local bone = byName[name]
		assert(bone, `BoneAnimator: osso {name} não existe em {model.Name}`)
		bones[i] = bone
		rest[i] = root.CFrame:ToObjectSpace(bone.WorldCFrame).Rotation
	end
	local clips: { [string]: Clip } = {}
	for name, raw in data.Clips do
		clips[name] = parseClip(raw, data, rest, scale or model:GetScale())
	end
	return setmetatable({
		Current = nil,
		Time = 0,
		_bones = bones,
		_clips = clips,
		_from = {},
		_pose = {},
		_fade = 1,
		_fadeTime = 0,
	}, BoneAnimator) :: any
end

-- Troca de animação, misturando com a pose atual durante fade segundos.
function BoneAnimator.Play(self: Animator, name: string, fade: number?)
	assert(self._clips[name], `BoneAnimator: animação {name} não existe`)
	self.Current = name
	self.Time = 0
	self._from = table.clone(self._pose)
	self._fadeTime = fade or 0.3
	self._fade = if next(self._from) and self._fadeTime > 0 then 0 else 1
end

-- Avança dt segundos e aplica a pose. Devolve true quando uma animação sem loop chegou ao fim.
function BoneAnimator.Step(self: Animator, dt: number): boolean
	local clip = if self.Current then self._clips[self.Current] else nil
	if not clip then
		return false
	end
	self.Time += dt
	local finished = not clip.Loop and self.Time >= clip.Length
	local t = if clip.Loop then self.Time % clip.Length else math.min(self.Time, clip.Length)
	local i = 1
	while i < #clip.Times - 1 and clip.Times[i + 1] <= t do
		i += 1
	end
	local a, b = clip.Frames[i], clip.Frames[i + 1]
	local alpha = math.clamp((t - clip.Times[i]) / (clip.Times[i + 1] - clip.Times[i]), 0, 1)
	if self._fade < 1 then
		self._fade = math.min(1, self._fade + dt / self._fadeTime)
	end
	local blend = self._fade * self._fade * (3 - 2 * self._fade)
	for index, bone in self._bones do
		local pose = a[index]:Lerp(b[index], alpha)
		if blend < 1 then
			pose = self._from[index]:Lerp(pose, blend)
		end
		self._pose[index] = pose
		bone.Transform = pose
	end
	return finished
end

return BoneAnimator
