extends RefCounted

static func stream(id: String) -> AudioStreamWAV:
	var audio := AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=22050
	var door := id=="exploration_door"
	var duration := .68 if door else .22
	var bytes := PackedByteArray()
	var count := int(duration*audio.mix_rate)
	bytes.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed=729 if door else 811
	var noise_low := 0.0
	for i in range(count):
		var t := float(i)/audio.mix_rate
		var noise := rng.randf_range(-1,1)
		noise_low=lerpf(noise_low,noise,.065)
		var value := 0.0
		if door:
			var slide := sin(PI*t/duration)
			value=(sin(TAU*(94*t+18*t*t))*.09+noise_low*.31)*slide
			value+=noise*exp(-t*90)*.1
			if t>.56: value+=(noise*.08+sin(TAU*310*t)*.1)*exp(-(t-.56)*65)
		else:
			value=sin(TAU*(71*t-24*t*t))*exp(-t*34)*.18
			value+=noise_low*exp(-t*17)*.3+noise*exp(-t*110)*.065
		value*=minf(1,t*1400)*clampf((duration-t)*120,0,1)
		bytes.encode_s16(i*2,int(clampf(value,-1,1)*18000))
	audio.data=bytes
	return audio
