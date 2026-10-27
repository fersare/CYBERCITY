extends RefCounted

static func stream(id: String) -> AudioStreamWAV:
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	var duration := .34 if id in ["combat_neural","combat_reload","combat_heal"] else (.24 if id=="combat_parry" else (.20 if id=="combat_hit" else .18))
	var count := int(duration*audio.mix_rate)
	var samples := PackedByteArray()
	samples.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	var filtered := 0.0
	for i in range(count):
		var t := float(i)/audio.mix_rate
		var noise := rng.randf_range(-1,1)
		filtered = lerpf(filtered,noise,.3)
		var value := 0.0
		match id:
			"combat_attack":
				value = noise*exp(-t*100)*.62+sin(TAU*(130*t-180*t*t))*exp(-t*27)*.28+filtered*exp(-t*23)*.15
			"combat_rifle":
				value=noise*exp(-t*80)*.7+sin(TAU*76*t)*exp(-t*21)*.4+filtered*exp(-t*33)*.2
			"combat_melee":
				value=filtered*sin(PI*minf(t/.16,1))*exp(-t*18)*.55+sin(TAU*(230*t-620*t*t))*exp(-t*31)*.14
			"combat_neural":
				value=(sin(TAU*(470*t+190*t*t))*.2+sin(TAU*941*t)*.12)*sin(PI*t/duration)+filtered*exp(-t*12)*.1
			"combat_reload":
				value=filtered*exp(-t*75)*.45+sin(TAU*930*t)*exp(-t*60)*.15
				if t>.16: value+=noise*exp(-(t-.16)*95)*.45+sin(TAU*1470*t)*exp(-(t-.16)*55)*.15
			"combat_heal":
				value=(sin(TAU*660*t)+sin(TAU*990*t)*.4)*sin(PI*t/duration)*.16
			"combat_hit":
				value = sin(TAU*92*t)*exp(-t*29)*.4+noise*exp(-t*78)*.22+sin(TAU*760*t)*exp(-t*22)*.14
			"combat_parry":
				value = (sin(TAU*1360*t)+sin(TAU*2130*t)*.4)*exp(-t*18)*.24+noise*exp(-t*110)*.2
		value *= minf(1,t*1800)*clampf((duration-t)*180,0,1)
		samples.encode_s16(i*2,int(clampf(value,-1,1)*19000))
	audio.data = samples
	return audio
