extends Node
## Garde le menu en face du joueur dans le casque.
## Au lancement, le casque ne donne pas encore sa position : recentrer tout de suite ne fait rien.
## On attend donc sa première vraie position, puis on recentre. On recommence quand le joueur
## réinitialise la vue avec le bouton Meta.

const DELAI := 0.3

var _action: Callable
var _reste := -1.0
var _vu := false
var _actif := false


## xr : l'interface OpenXR. action : la fonction du jeu qui recentre la vue.
func suivre(xr: XRInterface, action: Callable) -> void:
	_action = action
	process_mode = Node.PROCESS_MODE_ALWAYS
	if xr.has_signal("pose_recentered"):
		xr.connect("pose_recentered", _demander)
	if xr.has_signal("session_focussed"):
		xr.connect("session_focussed", _premiere_fois_actif)


## Le casque annonce le changement un peu avant de l'appliquer : on laisse passer quelques images.
func _demander() -> void:
	_reste = DELAI


func _premiere_fois_actif() -> void:
	if not _actif:
		_actif = true
		_demander()


func _process(delta: float) -> void:
	if not _vu and _casque_suivi():
		_vu = true
		_demander()
	if _reste < 0.0 or not _vu:
		return
	_reste -= delta
	if _reste < 0.0:
		_action.call()


func _casque_suivi() -> bool:
	var tete := XRServer.get_tracker(&"head") as XRPositionalTracker
	if tete == null:
		return false
	var pose := tete.get_pose(&"default")
	return pose != null and pose.has_tracking_data and pose.tracking_confidence != XRPose.XR_TRACKING_CONFIDENCE_NONE
