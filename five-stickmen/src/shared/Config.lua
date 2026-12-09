local Config = {
	WalkSpeed = 14,
	SprintSpeed = 22,
	CrouchSpeed = 7,
	SprintStaminaDrain = 20,
	StaminaRegen = 12,
	MaxStamina = 100,

	MonsterHeight = 17,
	PatrolSpeed = { 8, 10, 12 },
	ChaseSpeed = { 16, 20, 24 },
	DetectRadius = { 45, 65, 85 },
	HearingRadius = { 60, 90, 120 },
	LoseSightTime = 4,
	PatienceTime = 9,
	BreakTime = 0.9,

	HideEscapeDistance = 7,
}

Config.Chapters = {
	[1] = { objective = "Chapitre 1 — Le réveil : trouve la poignée dans la chambre", aggression = 1, monsterActive = false },
	[2] = { objective = "Chapitre 2 — Le bâtiment : répare les 3 leviers (0/3)", aggression = 1, monsterActive = true },
	[3] = { objective = "Chapitre 3 — La chasse : traverse la grande porte, IL arrive", aggression = 2, monsterActive = true },
	[4] = { objective = "Chapitre 4 — La destruction : trouve la clé rouillée", aggression = 2, monsterActive = true },
	[5] = { objective = "Chapitre 5 — L'évasion : ouvre la grande sortie", aggression = 3, monsterActive = true },
}

return Config
