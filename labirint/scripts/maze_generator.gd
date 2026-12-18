class_name MazeGenerator
extends RefCounted

const WALL := 0
const FLOOR := 1

var cols: int = 0
var rows: int = 0
var grid_width: int = 0
var grid_height: int = 0
var grid: PackedByteArray
var seed_used: int = 0
var start_cell: Vector2i
var finish_cell: Vector2i
var stats: Dictionary = {}

var _parent: PackedInt32Array
var _rank: PackedInt32Array
var _rng := RandomNumberGenerator.new()


func generate(p_cols: int, p_rows: int, p_seed: int = 0) -> void:
	cols = maxi(p_cols, 2)
	rows = maxi(p_rows, 2)
	grid_width = cols * 2 + 1
	grid_height = rows * 2 + 1
	if p_seed == 0:
		p_seed = randi()
	seed_used = p_seed
	_rng.seed = p_seed

	grid.resize(grid_width * grid_height)
	grid.fill(WALL)

	_parent.resize(cols * rows)
	_rank.resize(cols * rows)
	for i in cols * rows:
		_parent[i] = i
		_rank[i] = 0

	var walls: Array = []
	for cy in rows:
		for cx in cols:
			_put(cx * 2 + 1, cy * 2 + 1, FLOOR)
			var cell: int = cy * cols + cx
			if cx + 1 < cols:
				walls.append([Vector2i(cx * 2 + 2, cy * 2 + 1), cell, cell + 1])
			if cy + 1 < rows:
				walls.append([Vector2i(cx * 2 + 1, cy * 2 + 2), cell, cell + cols])

	for i in range(walls.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp = walls[i]
		walls[i] = walls[j]
		walls[j] = tmp

	var opened: int = 0
	var scanned: int = 0
	for wall in walls:
		scanned += 1
		var cell_a: int = wall[1]
		var cell_b: int = wall[2]
		if _find(cell_a) == _find(cell_b):
			continue
		_union(cell_a, cell_b)
		var pos: Vector2i = wall[0]
		grid[pos.y * grid_width + pos.x] = FLOOR
		opened += 1
		if opened == cols * rows - 1:
			break

	start_cell = Vector2i(0, 0)
	finish_cell = _farthest_cell(start_cell)
	var path_length: int = _bfs_distance(start_cell, finish_cell)

	stats = {
		"seed": seed_used,
		"cols": cols,
		"rows": rows,
		"grid_width": grid_width,
		"grid_height": grid_height,
		"cells": cols * rows,
		"walls_total": walls.size(),
		"walls_scanned": scanned,
		"passages_opened": opened,
		"path_length": path_length,
	}


func is_floor(gx: int, gy: int) -> bool:
	if gx < 0 or gy < 0 or gx >= grid_width or gy >= grid_height:
		return false
	return grid[gy * grid_width + gx] == FLOOR


func cell_to_tile(cell: Vector2i) -> Vector2i:
	return Vector2i(cell.x * 2 + 1, cell.y * 2 + 1)
	

func _put(gx: int, gy: int, value: int) -> void:
	grid[gy * grid_width + gx] = value


func _find(cell: int) -> int:
	var root: int = cell
	while _parent[root] != root:
		root = _parent[root]
	# сжатие путей
	while _parent[cell] != root:
		var next: int = _parent[cell]
		_parent[cell] = root
		cell = next
	return root


func _union(a: int, b: int) -> void:
	var root_a: int = _find(a)
	var root_b: int = _find(b)
	if root_a == root_b:
		return
	if _rank[root_a] < _rank[root_b]:
		var tmp: int = root_a
		root_a = root_b
		root_b = tmp
	if _rank[root_a] == _rank[root_b]:
		_rank[root_a] += 1
	_parent[root_b] = root_a


func _cell_distances(start: Vector2i) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(cols * rows)
	dist.fill(-1)
	var queue: Array[Vector2i] = [start]
	dist[start.y * cols + start.x] = 0
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var d: int = dist[cur.y * cols + cur.x]
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + dir
			if nxt.x < 0 or nxt.y < 0 or nxt.x >= cols or nxt.y >= rows:
				continue
			if dist[nxt.y * cols + nxt.x] != -1:
				continue
			var wall_tile: Vector2i = Vector2i(cur.x + nxt.x + 1, cur.y + nxt.y + 1)
			if grid[wall_tile.y * grid_width + wall_tile.x] != FLOOR:
				continue
			dist[nxt.y * cols + nxt.x] = d + 1
			queue.append(nxt)
	return dist


func _farthest_cell(start: Vector2i) -> Vector2i:
	var dist := _cell_distances(start)
	var best: Vector2i = start
	var best_d: int = 0
	for cy in rows:
		for cx in cols:
			var d: int = dist[cy * cols + cx]
			if d > best_d:
				best_d = d
				best = Vector2i(cx, cy)
	return best


func _bfs_distance(a: Vector2i, b: Vector2i) -> int:
	return _cell_distances(a)[b.y * cols + b.x]
