class_name GameState
extends Node
## Estado base da máquina de estados (ver docs/03-arquitetura.md).
## Estados podem ser filhos da StateMachine na cena OU criados por código
## (state_machine.add_state). Sempre acesse o corpo controlado via body().


var state_machine: StateMachine


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## O nó controlado pela máquina (ex.: o Player). StateMachine é filha do corpo.
func body() -> Node:
	return state_machine.get_parent() if state_machine else null
