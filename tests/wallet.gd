extends SceneTree
const Wallet = preload("res://wallet.gd")

func _initialize():
	var farm := "res://.tests/ledger_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var a := Wallet.new()
	a.path = farm
	if a.record(1,1) or not a.record(1,-1,3) or not a.record(0,2) or a.record(1,2):
		quit(1)
		return
	var b := Wallet.new()
	b.path = farm
	b.load_book()
	if b.data.cash!=1940 or b.data.rows.size()!=2 or b.data.owned!=[2]:
		quit(2)
		return
	var bad := FileAccess.open(farm,FileAccess.WRITE)
	bad.store_string("{}")
	bad.close()
	b.load_book()
	if not b.from_backup or not b.writable or b.data.cash!=2100 or not b.record(1,0):
		quit(3)
		return
	a.load_book()
	if a.data.cash!=1980 or a.data.owned!=[0] or a.data.rows[0][1]!=1:
		quit(4)
		return
	print("PASS ledger saved, no overdraft, guest purchase, duplicate rejected, backup restored")
	quit(0)
