class_name StateMachine
extends Node
## Máquina de estados genérica e leve (ver docs/03-arquitetura.md).
##
## Estados = nós filhos do tipo GameState (na cena ou via add_state em código).
## O corpo controlado é o PAI desta máquina (ex.: Player).
##
## Uso:
##   var sm: StateMachine = $StateMachine
##   sm.add_state(&"idle", IdleState.new())
##   sm.start(&"idle")
##   # dentro de um estado: state_machine.transition(&"run")

var current_state: GameState
var states: Dictionary = {}


func _ready() -> void:
	for child in get_children():
		if child is GameState:
			states[String(child.name)] = child
			child.state_machine = self


## Registra um estado criado por código.
func add_state(state_name: StringName, state: GameState) -> void:
	states[String(state_name)] = state
	state.state_machine = self
	if state.get_parent() == null:
		add_child(state)


func start(state_name: StringName) -> void:
	transition(state_name)


func transition(to: StringName, msg: Dictionary = {}) -> void:
	var key := String(to)
	if not states.has(key):
		push_error("StateMachine: estado inexistente '%s'" % key)
		return
	if current_state != null:
		current_state.exit()
	current_state = states[key]
	current_state.enter(msg)


func _unhandled_input(event: InputEvent) -> void:
	if current_state != null:
		current_state.handle_input(event)


func _process(delta: float) -> void:
	if current_state != null:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)
