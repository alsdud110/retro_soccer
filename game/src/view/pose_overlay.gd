## 애니메이션 위에 덧씌우는 절차적 자세(킥·태클·다이빙 등).
## 원본 팩에 없는 동작을 뼈 회전으로 직접 만든다. 축은 모델 공간(+Z 정면, X 옆, Y 위).
class_name PoseOverlay
extends SkeletonModifier3D

## [{bone:String, axis:Vector3, deg:float}] 순서대로(부모 → 자식) 적용
var layers: Array[Dictionary] = []
var _cache: Dictionary = {}


func _bone(sk: Skeleton3D, n: String) -> int:
	if not _cache.has(n):
		_cache[n] = sk.find_bone(n)
	return _cache[n]


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or layers.is_empty():
		return
	for l in layers:
		var b := _bone(sk, l["bone"])
		if b < 0:
			continue
		var ang: float = deg_to_rad(float(l["deg"]))
		if absf(ang) < 0.0001:
			continue
		var gp := sk.get_bone_global_pose(b)
		var la: Vector3 = (gp.basis.inverse() * (l["axis"] as Vector3)).normalized()
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion(la, ang))
