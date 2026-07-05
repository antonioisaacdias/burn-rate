extends GutTest


func test_same_seed_same_stream() -> void:
	var a := SeededRng.new(42).stream("world")
	var b := SeededRng.new(42).stream("world")
	assert_eq(a.randi(), b.randi())


func test_streams_are_independent() -> void:
	var seeds := SeededRng.new(42)
	assert_ne(seeds.stream("world").randi(), seeds.stream("market").randi())


func test_different_seeds_differ() -> void:
	assert_ne(SeededRng.new(1).stream("world").randi(), SeededRng.new(2).stream("world").randi())


func test_stream_seed_is_stable_across_versions() -> void:
	var rng := SeededRng.new(42).stream("world")
	assert_eq(rng.seed, 4393874363948777681)
