class_name StoryGoal
extends RefCounted
## What the story asks of the hero now, in one line, and the name of the chapter. It is never kept: it comes from the campaign and from the contracts.


## Empty when the seven kings fell.
static func chapter() -> StringName:
	var king: StringName = Session.campaign.king_now()
	return &"" if king == &"" else StringName("CHAPTER_%s" % String(king).trim_prefix("king_"))


## The line for the Sky Lobby.
static func at_home() -> String:
	var quest: QuestLine = Session.quest
	if Session.campaign.king_now() != Campaign.BISHOP:
		return beyond()
	if quest.is_done():
		return tr_of(&"GOAL_PRIZE")
	if quest.id() == &"bishop" or quest.is_over():
		return tr_of(&"GOAL_BISHOP")
	var step: Dictionary = quest.now()
	var text: String = tr_of(&"GOAL_EVENT" if quest.is_event() else &"GOAL_CONTRACT") % tr_of(step["title"])
	return text if step["need"] == 1 else "%s  %d/%d" % [text, quest.done, step["need"]]


## What is not a contract of the bishop: the way to the next king, or that he did not show himself yet.
static func beyond() -> String:
	match Session.campaign.king_now():
		&"", Campaign.FIRST_KING, Campaign.BISHOP:
			return ""
		Campaign.JESTER:
			return tr_of(&"GOAL_CIRCUS")
	return tr_of(&"GOAL_WAIT") % WorldLevel.now()


static func tr_of(key: StringName) -> String:
	return TranslationServer.translate(key)
