extends RefCounted

# One seamless second of turbine whine and filtered exhaust noise.
static func synthesize() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = stream.mix_rate
	var samples := PackedByteArray()
	samples.resize(stream.mix_rate*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 150
	var noise := 0.0
	for i in stream.mix_rate:
		var t := TAU*i/stream.mix_rate
		noise = lerpf(noise,rng.randf_range(-1,1),0.15)
		var motor := 0.32*sin(t*74)+0.16*sin(t*147)+0.08*sin(t*366+sin(t*4))
		samples.encode_s16(i*2,int((motor+noise*0.36)*30000))
	stream.data = samples
	return stream
