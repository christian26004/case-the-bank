extends AudioStreamPlayer

func play_music() -> void:
	if not playing:
		play()

func stop_music() -> void:
	stop()
