extends RigidBody2D

const DAMAGE: int = 1

@onready var sprite: Sprite2D = $Sprite2D # Remplacez par le nom exact de votre nœud Sprite
var frozen: bool = false

func _process(_delta: float) -> void:
    if frozen:
        return
    # On vérifie que le RigidBody est bien en mouvement pour éviter de réinitialiser l'angle à 0 à l'arrêt
    if linear_velocity.length() > 10.0: 
        $Sprite2D.rotation = linear_velocity.angle()

func stop() -> void:
    frozen = true
    set_physics_process(false)
    process_mode = Node.PROCESS_MODE_DISABLED

func apply_damage(enemy):
    enemy.take_damage(DAMAGE)
