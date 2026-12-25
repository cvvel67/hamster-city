// Procedural hamster rig: every clip is a pose function evaluated in the vertex shader,
// so a whole crowd is one MultiMesh draw call. CUSTOM: x = clip + 32 * previous clip,
// z = blend 0..1 + 2 * cheek steps (0..8). The phase in seconds and the look (see Resident.code) travel
// in two idle cells of the instance matrix: browsers squeeze CUSTOM into half floats.

const int A_IDLE = 0;
const int A_WALK = 1;
const int A_RUN = 2;
const int A_CARRY = 3;
const int A_HAMMER = 4;
const int A_DIG = 5;
const int A_STIR = 6;
const int A_SIT = 7;
const int A_EAT = 8;
const int A_SLEEP = 9;
const int A_CHEER = 10;
const int A_TALK = 11;
const int A_WAVE = 12;
const int A_GROOM = 13;
const int A_WOW = 14;
const int A_DANCE = 15;
const int A_ROW = 16;
const int A_PICK = 17;
const int A_READ = 18;
const int A_SITEAT = 19;
const int A_STRUM = 20;
const int A_KICK = 21;
const int A_COWER = 22;
const int A_BWALK = 23;   // walking under an umbrella
const int A_BSTAND = 24;
const int A_SKATE = 25;
const int A_BLOW = 26;    // flute, soap bubbles
const int A_THROW = 27;
const int A_DRUM = 28;
const int A_JUMP = 29;    // one long jump, 1.1 s
const int A_HUG = 30;
const int A_POSE = 31;    // showing off new clothes

const vec3 CLOTH[12] = vec3[](vec3(0.835, 0.275, 0.247), vec3(0.949, 0.698, 0.220), vec3(0.247, 0.616, 0.576), vec3(0.306, 0.565, 0.741), vec3(0.482, 0.290, 0.470), vec3(0.518, 0.714, 0.282), vec3(0.925, 0.514, 0.212), vec3(0.953, 0.647, 0.635), vec3(0.220, 0.341, 0.498), vec3(0.992, 0.925, 0.796), vec3(0.773, 0.196, 0.310), vec3(0.647, 0.561, 0.80));

struct Pose {
	vec3 root;
	float lean, roll, twist, squash;
	vec3 head;   // nod, turn, tilt
	vec3 al, ar; // x forward raise, y spread, z inward
	float ll, lr;
	vec2 reach;  // shoulders pushed inwards / forwards so paws meet at the mouth
	float eye, cheek, tool, smile; // smile: closed-eye curve, 1 = happy arch, -1 = asleep
};

Pose pose_of(int a, float p, float seed) {
	Pose q;
	q.root = vec3(0.0); q.lean = 0.0; q.roll = 0.0; q.twist = 0.0; q.squash = 0.0;
	q.head = vec3(0.0); q.al = vec3(0.0); q.ar = vec3(0.0); q.ll = 0.0; q.lr = 0.0;
	q.cheek = 0.0; q.tool = 0.0; q.smile = 0.0; q.reach = vec2(0.0);
	float b = fract(p * 0.21 + seed * 7.3);
	q.eye = 1.0 - smoothstep(0.0, 0.010, b) * (1.0 - smoothstep(0.02, 0.034, b));
	float br = sin(p * 2.3 + seed * 20.0);
	if (a == A_IDLE) {
		q.squash = br * 0.016;
		q.head = vec3(sin(p * 0.9 + seed * 9.0) * 0.07, sin(p * 0.6 + seed * 31.0) * 0.38 * smoothstep(-0.2, 0.6, sin(p * 0.37 + seed * 5.0)), sin(p * 0.5 + seed) * 0.06);
		q.al.x = br * 0.05; q.ar.x = br * 0.05;
	} else if (a == A_WALK || a == A_CARRY) {
		float w = p * 13.0;
		float s = sin(w);
		q.ll = s * 0.75; q.lr = -s * 0.75;
		q.root.y = abs(cos(w)) * 0.045;
		q.roll = s * 0.075; q.twist = s * 0.10;
		q.head = vec3(sin(w * 2.0) * 0.03, -s * 0.06, -s * 0.05);
		q.squash = -abs(s) * 0.02;
		if (a == A_WALK) {
			q.lean = 0.05; q.al.x = -s * 0.65; q.ar.x = s * 0.65;
		} else {
			q.lean = -0.07; q.al = vec3(1.02, 0.0, 0.28); q.ar = vec3(1.02, 0.0, 0.28);
		}
	} else if (a == A_RUN) {
		float w = p * 19.0;
		float s = sin(w);
		q.ll = s * 1.05; q.lr = -s * 1.05;
		q.root.y = abs(cos(w)) * 0.085;
		q.lean = 0.24; q.roll = s * 0.05;
		q.head = vec3(-0.16 + sin(w * 2.0) * 0.04, 0.0, 0.0);
		q.al.x = 0.5 - s * 0.8; q.ar.x = 0.5 + s * 0.8;
		q.squash = abs(cos(w)) * 0.05 - 0.02;
	} else if (a == A_HAMMER || a == A_PICK) {
		float c = fract(p * (a == A_HAMMER ? 1.35 : 0.85));
		float up = smoothstep(0.0, 0.45, c) * (1.0 - smoothstep(0.52, 0.62, c));
		float hit = smoothstep(0.58, 0.63, c) * (1.0 - smoothstep(0.66, 0.9, c));
		q.ar = vec3(0.75 + up * 1.75, 0.0, 0.1);
		q.al = a == A_PICK ? vec3(0.75 + up * 1.65, 0.0, 0.35) : vec3(0.7, 0.0, 0.2);
		q.lean = 0.20 - up * 0.30 + hit * 0.10;
		q.head = vec3(0.12 + up * 0.18, 0.0, 0.0);
		q.squash = up * 0.05 - hit * 0.09;
		q.tool = up * 0.35;
		q.ll = 0.12; q.lr = -0.12;
	} else if (a == A_DIG) {
		float c = p * 4.2;
		float s = sin(c) * 0.5 + 0.5;
		q.lean = 0.16 + s * 0.26;
		q.al = vec3(1.25 - s * 0.45, 0.0, 0.30); q.ar = vec3(1.0 - s * 0.35, 0.0, 0.15);
		q.head = vec3(0.08 - s * 0.1, 0.0, 0.05 * sin(c * 0.5));
		q.root.z = s * 0.03;
		q.squash = -s * 0.03;
		q.ll = 0.18; q.lr = -0.18;
	} else if (a == A_STIR) {
		float w = p * 4.6;
		q.al = vec3(1.1 + 0.18 * sin(w), 0.22 * cos(w), 0.30); q.ar = vec3(1.2 + 0.18 * sin(w), -0.22 * cos(w), 0.30);
		q.twist = 0.12 * sin(w); q.lean = 0.10 + 0.05 * cos(w);
		q.head = vec3(0.10, -0.08 * sin(w), 0.05 * cos(w * 0.5));
		q.squash = 0.012 * sin(w * 2.0);
	} else if (a == A_SIT || a == A_SITEAT || a == A_READ) {
		q.root.y = -0.045; q.ll = 1.25 + 0.06 * sin(p * 1.4 + seed * 8.0); q.lr = 1.25 - 0.06 * sin(p * 1.4 + seed * 8.0);
		q.lean = -0.07; q.squash = br * 0.016 - 0.03;
		q.head = vec3(0.03 * br, sin(p * 0.5 + seed * 17.0) * 0.3 * smoothstep(0.0, 0.7, sin(p * 0.33 + seed * 3.0)), 0.05 * sin(p * 0.7));
		q.al = vec3(0.25, 0.0, 0.1); q.ar = vec3(0.25, 0.0, 0.1);
		if (a == A_READ) {
			q.al = vec3(1.15, 0.0, 0.35); q.ar = vec3(1.15, 0.0, 0.35);
			q.head = vec3(0.22, sin(p * 0.9) * 0.14, 0.0);
		}
	}
	if (a == A_EAT || a == A_SITEAT) {
		float g = smoothstep(-0.3, 0.1, sin(p * 1.7 + seed * 6.0));
		float n = sin(p * 26.0) * g;
		q.al = vec3(1.30 + n * 0.05, 0.0, 0.55); q.ar = vec3(1.30 - n * 0.05, 0.0, 0.55); q.reach = vec2(0.045, 0.125);
		q.head = vec3(0.10 + n * 0.035, 0.06 * sin(p * 0.8), 0.04 * sin(p * 1.3));
		q.cheek = 0.55 + 0.25 * n;
		q.squash += 0.008 * n;
	} else if (a == A_SLEEP) {
		float s = sin(p * 1.25 + seed * 9.0);
		q.root.y = -0.05; q.lean = 0.34; q.head = vec3(0.42 + s * 0.03, 0.0, 0.10);
		q.squash = s * 0.035 - 0.06; q.eye = 0.0; q.smile = -1.0;
		q.al = vec3(0.7, 0.0, 0.4); q.ar = vec3(0.7, 0.0, 0.4); q.ll = 0.9; q.lr = 0.9;
	} else if (a == A_CHEER) {
		float c = fract(p * 1.75);
		float air = clamp(c / 0.72, 0.0, 1.0);
		q.root.y = 4.0 * air * (1.0 - air) * 0.30;
		q.squash = 0.09 * sin(air * 3.1416) - 0.14 * smoothstep(0.72, 0.80, c) * (1.0 - smoothstep(0.86, 1.0, c));
		q.al = vec3(2.75 + 0.25 * sin(p * 21.0), 0.35, 0.0); q.ar = vec3(2.75 - 0.25 * sin(p * 21.0), 0.35, 0.0);
		q.head = vec3(-0.20, 0.0, 0.10 * sin(p * 5.5));
		q.ll = 0.25 * air; q.lr = -0.25 * air;
		q.eye = step(0.45, fract(p * 0.44 + seed)); q.smile = 1.0;
	} else if (a == A_TALK) {
		q.squash = br * 0.018;
		float e = smoothstep(-0.3, 0.4, sin(p * 1.1 + seed * 12.0));
		q.ar = vec3(1.25 * e + 0.32 * sin(p * 6.0) * e, 0.25 * e, 0.0);
		q.al = vec3(0.55 * e + 0.2 * sin(p * 4.3 + 1.0) * e, 0.1, 0.1);
		q.head = vec3(0.07 * sin(p * 5.2) * e, 0.14 * sin(p * 1.6), 0.09 * sin(p * 2.3));
		q.root.y = abs(sin(p * 5.2)) * 0.012 * e;
	} else if (a == A_WAVE) {
		q.squash = br * 0.018;
		q.ar = vec3(2.55, 0.35 + 0.42 * sin(p * 10.0), 0.0);
		q.al.x = 0.1; q.head = vec3(-0.08, 0.0, 0.12 + 0.05 * sin(p * 5.0)); q.roll = 0.05;
	} else if (a == A_GROOM) {
		float s = sin(p * 11.0);
		q.al = vec3(1.80 + 0.22 * s, 0.0, 0.40); q.ar = vec3(1.80 - 0.22 * s, 0.0, 0.40); q.reach = vec2(0.02, 0.15);
		q.head = vec3(0.18 + 0.08 * s, 0.10 * sin(p * 3.0), 0.12 * sin(p * 3.0));
		q.eye = 0.0; q.smile = 1.0; q.squash = -0.02; q.lean = 0.05;
	} else if (a == A_WOW) {
		float j = exp(-fract(p * 0.5) * 7.0);
		q.squash = 0.07 + 0.05 * j; q.root.y = 0.10 * j;
		q.head = vec3(-0.18, 0.0, 0.0); q.eye = 1.22;
		q.al = vec3(1.35, 0.1, 0.5); q.ar = vec3(1.35, 0.1, 0.5); q.reach = vec2(0.02, 0.10);
	} else if (a == A_DANCE) {
		float w = p * 6.4;
		q.roll = 0.17 * sin(w); q.twist = 0.35 * sin(w * 0.5);
		q.root = vec3(0.05 * sin(w), abs(sin(w)) * 0.05, 0.0);
		q.al = vec3(1.7 + 0.8 * sin(w), 0.3, 0.0); q.ar = vec3(1.7 - 0.8 * sin(w), 0.3, 0.0);
		q.head = vec3(0.0, 0.0, -0.18 * sin(w)); q.squash = 0.03 * cos(w * 2.0);
		q.ll = 0.3 * max(sin(w), 0.0); q.lr = 0.3 * max(-sin(w), 0.0);
		q.eye = step(0.5, fract(p * 0.3 + seed)); q.smile = 1.0;
	} else if (a == A_STRUM) {
		float w = p * 4.4;
		q.al = vec3(1.02, 0.42, 0.05); q.ar = vec3(1.00 + 0.17 * sin(w * 2.0), 0.0, 0.60 + 0.10 * cos(w * 2.0));
		q.roll = 0.08 * sin(w); q.root.y = abs(sin(w)) * 0.022; q.head = vec3(-0.08, 0.10 * sin(w * 0.5), 0.13 * sin(w));
		q.eye = step(0.55, fract(p * 0.17 + seed)); q.smile = 1.0; q.lr = 0.22 * max(sin(w), 0.0);
	} else if (a == A_DRUM) {
		float w = p * 8.8;
		q.al = vec3(1.02 + 0.34 * max(sin(w), -0.2), 0.0, 0.42); q.ar = vec3(1.02 + 0.34 * max(-sin(w), -0.2), 0.0, 0.42);
		q.root.y = abs(sin(w * 0.5)) * 0.022; q.head = vec3(0.06 * sin(w), 0.0, 0.10 * sin(w * 0.5)); q.smile = 1.0;
		q.eye = step(0.4, fract(p * 0.13 + seed));
	} else if (a == A_BLOW) {
		float c = fract(p * 0.32 + seed);
		float puff = smoothstep(0.15, 0.35, c) * (1.0 - smoothstep(0.75, 0.9, c));
		q.al = vec3(1.36, 0.0, 0.42 + 0.03 * sin(p * 11.0)); q.ar = vec3(1.36, 0.0, 0.42 + 0.03 * cos(p * 9.0)); q.reach = vec2(0.03, 0.10);
		q.head = vec3(-0.06 - puff * 0.08, 0.10 * sin(p * 1.7), 0.10 * sin(p * 2.2)); q.cheek = puff * 0.9;
		q.squash = (1.0 - puff) * 0.03; q.roll = 0.05 * sin(p * 2.2);
	} else if (a == A_KICK) {
		float c = fract(p * 0.62);
		float back = smoothstep(0.05, 0.26, c) * (1.0 - smoothstep(0.30, 0.40, c));
		float kick = smoothstep(0.32, 0.42, c) * (1.0 - smoothstep(0.50, 0.78, c));
		q.lr = -back * 0.9 + kick * 1.35; q.ll = -kick * 0.10;
		q.lean = back * 0.14 - kick * 0.20; q.roll = kick * 0.06;
		q.al = vec3(0.7 * back + 0.2, 0.35, 0.0); q.ar = vec3(-0.5 * back + 0.9 * kick, 0.45, 0.0);
		q.root.y = kick * 0.05; q.head = vec3(0.14 * back, 0.0, 0.0);
	} else if (a == A_COWER) {
		q.root = vec3(sin(p * 41.0) * 0.006, -0.05, 0.0); q.lean = 0.26; q.squash = -0.10;
		q.head = vec3(0.34, 0.12 * smoothstep(0.75, 0.95, sin(p * 0.9 + seed * 9.0)), 0.0);
		q.al = vec3(2.35, 0.0, 0.62); q.ar = vec3(2.35, 0.0, 0.62); q.reach = vec2(0.02, 0.06);
		q.ll = 0.5; q.lr = 0.5; q.eye = smoothstep(0.75, 0.95, sin(p * 0.9 + seed * 9.0)) * 1.15; q.smile = -1.0;
	} else if (a == A_BWALK || a == A_BSTAND) {
		if (a == A_BWALK) {
			float w = p * 13.0;
			float s = sin(w);
			q.ll = s * 0.75; q.lr = -s * 0.75; q.root.y = abs(cos(w)) * 0.045;
			q.roll = s * 0.06; q.lean = 0.05; q.al.x = -s * 0.65; q.head = vec3(sin(w * 2.0) * 0.03, 0.0, -s * 0.04);
		} else {
			q.squash = br * 0.016; q.al.x = br * 0.05;
			q.head = vec3(-0.10, sin(p * 0.6 + seed * 31.0) * 0.3, sin(p * 0.5 + seed) * 0.06);
		}
		q.ar = vec3(1.28 + 0.03 * sin(p * 2.0), 0.0, 0.16); q.tool = -1.28 - q.lean;
	} else if (a == A_SKATE) {
		float w = p * 2.7 + seed * 6.0;
		float s = sin(w);
		q.ll = -max(s, 0.0) * 0.95; q.lr = -max(-s, 0.0) * 0.95;
		q.lean = 0.24; q.roll = s * 0.17; q.twist = -s * 0.12;
		q.al = vec3(-0.30 + 0.45 * s, 0.75, 0.0); q.ar = vec3(-0.30 - 0.45 * s, 0.75, 0.0);
		q.head = vec3(-0.18, 0.0, -s * 0.12); q.squash = -0.03 * abs(s);
		q.eye = step(0.12, fract(p * 0.19 + seed)); q.smile = 1.0;
	} else if (a == A_THROW) {
		float c = fract(p * 0.72);
		float wind_ = smoothstep(0.10, 0.40, c) * (1.0 - smoothstep(0.46, 0.56, c));
		float let_ = smoothstep(0.48, 0.58, c) * (1.0 - smoothstep(0.66, 0.95, c));
		q.ar = vec3(0.4 + wind_ * 2.4 + let_ * 0.9, wind_ * 0.35, 0.1); q.al = vec3(0.6 + wind_ * 0.5, 0.3, 0.0);
		q.lean = -wind_ * 0.22 + let_ * 0.26; q.twist = -wind_ * 0.35 + let_ * 0.30;
		q.ll = let_ * 0.35; q.lr = -let_ * 0.35; q.head = vec3(-0.05, wind_ * 0.2, 0.0); q.smile = 1.0;
	} else if (a == A_JUMP) {
		float c = clamp(p / 1.1, 0.0, 1.0);
		q.root.y = 4.0 * c * (1.0 - c) * 0.62;
		q.squash = 0.12 * sin(c * 3.1416);
		q.al = vec3(2.6, 0.55, 0.0); q.ar = vec3(2.6, 0.55, 0.0); q.ll = 0.8 * sin(c * 3.1416); q.lr = 0.5 * sin(c * 3.1416);
		q.head = vec3(-0.22, 0.0, 0.0); q.smile = 1.0; q.eye = 0.0;
	} else if (a == A_HUG) {
		float s = sin(p * 2.0);
		q.al = vec3(1.36, 0.10, 0.62); q.ar = vec3(1.22, 0.14, 0.62); q.reach = vec2(-0.02, 0.07);
		q.lean = 0.13; q.roll = 0.075 * s; q.squash = 0.02 * sin(p * 4.0) - 0.01;
		q.head = vec3(0.02, 0.10, 0.24 + 0.03 * s); q.eye = 0.0; q.smile = 1.0; q.root.y = abs(s) * 0.012;
	} else if (a == A_POSE) {
		float w = p * 1.9;
		float k = smoothstep(-0.25, 0.25, sin(w));
		q.al = mix(vec3(0.42, 0.95, 1.15), vec3(2.5, 0.42 + 0.12 * sin(p * 9.0), 0.0), k);
		q.ar = mix(vec3(2.5, 0.42 + 0.12 * sin(p * 9.0), 0.0), vec3(0.42, 0.95, 1.15), k);
		q.twist = 0.34 * sin(w); q.roll = -0.08 * sin(w); q.lean = -0.05;
		q.head = vec3(-0.08, -0.22 * sin(w), 0.15 * sin(w)); q.squash = 0.03 + 0.02 * cos(w * 2.0);
		q.ll = 0.22 * k; q.lr = 0.22 * (1.0 - k); q.smile = 1.0;
		q.eye = 1.0 - smoothstep(0.90, 0.93, abs(sin(w))) * 1.0;
	} else if (a == A_ROW) {
		float w = p * 2.6;
		q.root.y = -0.05; q.ll = 1.3; q.lr = 1.3; q.lean = 0.20 * sin(w);
		q.al = vec3(1.2 + 0.45 * cos(w), 0.0, 0.2); q.ar = vec3(1.2 + 0.45 * cos(w), 0.0, 0.2);
		q.head = vec3(-0.14 * sin(w), 0.2 * sin(p * 0.6), 0.0);
	}
	return q;
}

Pose mix_pose(Pose a, Pose b, float t) {
	Pose q;
	q.root = mix(a.root, b.root, t); q.lean = mix(a.lean, b.lean, t); q.roll = mix(a.roll, b.roll, t); q.twist = mix(a.twist, b.twist, t);
	q.squash = mix(a.squash, b.squash, t); q.head = mix(a.head, b.head, t); q.al = mix(a.al, b.al, t); q.ar = mix(a.ar, b.ar, t);
	q.ll = mix(a.ll, b.ll, t); q.lr = mix(a.lr, b.lr, t); q.eye = mix(a.eye, b.eye, t); q.cheek = mix(a.cheek, b.cheek, t); q.tool = mix(a.tool, b.tool, t); q.smile = mix(a.smile, b.smile, t); q.reach = mix(a.reach, b.reach, t);
	return q;
}

mat3 rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 ry(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

void rig(Pose q, int part, float hilite, bool kid, inout vec3 v, inout vec3 n) {
	float hw = 1.0, bw = 1.0;
	if (part == 0) { hw = smoothstep(0.38, 0.58, v.y); bw = smoothstep(0.02, 0.32, v.y); }
	else if (part >= 2) { hw = 0.0; }
	if (part == 7) hw = 1.0;
	if (part == 7) { // eyes blink around their own centre
		vec3 c = vec3(sign(v.x) * 0.128, 0.634, v.z);
		float shut = 1.0 - clamp(q.eye, 0.0, 1.0);
		float dx = (v.x - c.x) / 0.044;
		v.y = c.y + (v.y - c.y) * max(q.eye, 0.17) + shut * q.smile * 0.026 * (0.45 - dx * dx);
		if (hilite > 0.5) v = mix(v, vec3(c.x, c.y, 0.12), step(0.5, shut));
	}
	if (part == 0 || part == 1) { // cheek pouches
		vec3 c = vec3(sign(v.x) * 0.17, 0.53, 0.10);
		vec3 d = v - c;
		float w = exp(-dot(d, d) * 55.0) * q.cheek;
		v += normalize(d + vec3(sign(v.x) * 0.10, 0.0, 0.05)) * w * 0.062;
	}
	if (part == 2 || part == 3 || part == 8) {
		float s = part == 2 ? 1.0 : -1.0;
		vec3 a = part == 2 ? q.al : q.ar;
		vec3 pv = vec3(s * 0.205, 0.42, 0.045);
		if (part == 8) {
			vec3 hand = vec3(-0.252, 0.262, 0.187);
			mat3 t = rx(-q.tool);
			v = hand + t * (v - hand);
			n = t * n;
		}
		mat3 m = rx(-a.x) * rz(s * a.y - s * a.z * 0.55) * ry(-s * a.z);
		v = pv + m * (v - pv);
		v += vec3(-s * q.reach.x, 0.0, q.reach.y);
		n = m * n;
	} else if (part == 4 || part == 5) {
		vec3 pv = vec3(part == 4 ? 0.125 : -0.125, 0.14, 0.01);
		mat3 m = rx(-(part == 4 ? q.ll : q.lr));
		v = pv + m * (v - pv);
		n = m * n;
		bw = 0.0;
	}
	if (hw > 0.0) {
		vec3 pv = vec3(0.0, 0.47, -0.01);
		if (kid) v = mix(v, pv + (v - pv) * 1.17, hw);
		mat3 m = ry(q.head.y * hw) * rx(q.head.x * hw) * rz(q.head.z * hw);
		v = pv + m * (v - pv);
		n = m * n;
	}
	float sq = 1.0 + q.squash;
	v *= vec3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq));
	vec3 hip = vec3(0.0, 0.10, 0.0);
	mat3 b = rx(q.lean * bw) * rz(q.roll * bw) * ry(q.twist * bw);
	v = hip + b * (v - hip) + q.root;
	n = b * n;
}
