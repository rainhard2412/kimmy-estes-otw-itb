shader_type canvas_item;
// BADAN TIDAK MENYALA. Dipasang ke sprite Bara & Amora di arena bos terakhir.
//
// Arena ini menyalakan glow HDR (LastBossBloom.gd): warna > 1.0 memancar.
// Kedip "kena serangan" di battle-new/ (PoseAnimator.flash) menulis modulate
// 3.0-5.0, jadi tanpa shader ini badan ikut menyala-menyala. Di sini warna
// akhir dijepit ke <= 1.0: kedipnya tetap terlihat (memutih), tapi tidak
// pernah lewat ambang glow. Yang menyala hanya shader SERANGAN.
//
// Catatan Godot 4: COLOR yang masuk ke fragment() SUDAH berisi
// warna tekstur x modulate, jadi cukup dijepit.

void fragment() {
	COLOR = min(COLOR, vec4(1.0));
}
