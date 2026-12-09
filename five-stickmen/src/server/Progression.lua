local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Progression = {}
Progression.chapter = 1
Progression.leversDone = 0
Progression.handleFound = false
Progression.keyFound = false
Progression.barricadeBroken = false
Progression.OnChapterChanged = nil

local chapterValue, objectiveValue

function Progression.Setup()
	chapterValue = Instance.new("IntValue")
	chapterValue.Name = "Chapter"
	chapterValue.Value = 1
	chapterValue.Parent = ReplicatedStorage

	objectiveValue = Instance.new("StringValue")
	objectiveValue.Name = "Objective"
	objectiveValue.Value = Progression.ObjectiveText()
	objectiveValue.Parent = ReplicatedStorage
end

function Progression.Reset()
	Progression.chapter = 1
	Progression.leversDone = 0
	Progression.handleFound = false
	Progression.keyFound = false
	Progression.barricadeBroken = false
	if chapterValue then
		chapterValue.Value = 1
	end
	if objectiveValue then
		objectiveValue.Value = Progression.ObjectiveText()
	end
end

function Progression.ObjectiveText()
	local base = Config.Chapters[Progression.chapter].objective
	if Progression.chapter == 2 then
		base = "Chapitre 2 — Le bâtiment : répare les 3 leviers (" .. Progression.leversDone .. "/3)"
	elseif Progression.chapter == 4 and not Progression.keyFound then
		base = "Chapitre 4 — La destruction : trouve la clé rouillée"
	end
	return base
end

function Progression.RefreshObjective()
	if objectiveValue then
		objectiveValue.Value = Progression.ObjectiveText()
	end
end

function Progression.SetChapter(n)
	Progression.chapter = n
	if chapterValue then
		chapterValue.Value = n
	end
	Progression.RefreshObjective()
	if Progression.OnChapterChanged then
		Progression.OnChapterChanged(n)
	end
end

function Progression.GetChapter()
	return Progression.chapter
end

function Progression.GetAggression()
	return Config.Chapters[Progression.chapter].aggression
end

function Progression.IsMonsterActive()
	return Config.Chapters[Progression.chapter].monsterActive
end

return Progression
