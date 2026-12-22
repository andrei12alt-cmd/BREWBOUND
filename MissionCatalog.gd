extends RefCounted
class_name MissionCatalog

const MISSIONS := [
	{"name":"First Fists","objective":"Defeat 5 Training Bots","type":"kills","target":5,"kind":"Training Bot","reward_xp":100,"coins":20,"items":{"Feather":2}},
	{"name":"Chicken Chaos","objective":"Defeat 8 Runner Bots and collect 5 Feathers","type":"mixed","target":8,"kind":"Runner Bot","reward_xp":140,"coins":30,"items":{}},
	{"name":"Slime Trouble","objective":"Defeat 10 Brawler Bots and collect 3 Slime","type":"mixed","target":10,"kind":"Brawler Bot","reward_xp":180,"coins":40,"items":{}},
	{"name":"Forest Ambush","objective":"Defeat 12 Brawler Bots and collect 2 Fangs","type":"mixed","target":12,"kind":"Brawler Bot","reward_xp":220,"coins":50,"items":{}},
	{"name":"Mushroom Grove","objective":"Defeat poison bots, collect 3 Mushrooms, defeat Big Brawler","type":"boss","target":1,"kind":"Elite Bot","reward_xp":280,"coins":65,"items":{}},
	{"name":"First Brew","objective":"Brew your first power, then defeat 6 bots","type":"kills","target":6,"kind":"Brawler Bot","reward_xp":320,"coins":70,"items":{}},
	{"name":"Crystal Cave","objective":"Defeat Tank and ice bots, collect 2 Ice Crystals","type":"kills","target":8,"kind":"Tank Bot","reward_xp":380,"coins":80,"items":{}},
	{"name":"Lake Guardian","objective":"Defeat Shooter Bots, collect Fin and Shell, defeat Shell Tank","type":"kills","target":8,"kind":"Shooter Bot","reward_xp":430,"coins":90,"items":{}},
	{"name":"Cliff Run","objective":"Reach the summit and collect Big Feather","type":"reach","target":1,"kind":"Runner Bot","reward_xp":480,"coins":100,"items":{}},
	{"name":"Sky Islands","objective":"Defeat electric Shooters and Runners; collect 2 Shards","type":"kills","target":10,"kind":"Shooter Bot","reward_xp":540,"coins":110,"items":{}},
	{"name":"Stone Ruins","objective":"Defeat Rock Tanks; collect Rock and Horn","type":"kills","target":10,"kind":"Tank Bot","reward_xp":600,"coins":120,"items":{}},
	{"name":"Underground Arena","objective":"Survive 5 waves; final wave has 2 Elites","type":"waves","target":5,"kind":"Elite Bot","reward_xp":700,"coins":140,"items":{}},
	{"name":"Frozen Peak","objective":"Defeat Elite ice Tanks and Shooters; collect 3 Crystals","type":"kills","target":12,"kind":"Elite Bot","reward_xp":780,"coins":160,"items":{}},
	{"name":"Volcano Entrance","objective":"Defeat fire Brawlers and Runners; collect 2 Horns","type":"kills","target":12,"kind":"Brawler Bot","reward_xp":850,"coins":180,"items":{}},
	{"name":"Inside the Volcano","objective":"Defeat Elite fire bots and 2 Generals; collect Volcano Core","type":"boss","target":2,"kind":"Elite Bot","reward_xp":1000,"coins":220,"items":{}},
	{"name":"The First Cauldron","objective":"Defeat OMEGA, Guardian of the First Cauldron","type":"final_boss","target":1,"kind":"OMEGA","reward_xp":2000,"coins":500,"items":{"Omega Core":1}}
];
