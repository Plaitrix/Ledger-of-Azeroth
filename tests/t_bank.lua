local s = io.open("smoke19.lua"):read("*a")
s = s:gsub('print%("OK"%)%s*$', [[
ns.isForever = true
ns.db.settings.bankAlts = { ["juns-test"] = "Juns-Test" }
print("legacy all", ns.IsBankAlt("Juns Bank-Test"), ns.IsBankAlt("Juns Thewise-Test"))
ns.SetBankAlt("Juns Bank-Test", true) ns.SetBankAlt("Juns Thewise-Test", false)
print("after", ns.IsBankAlt("Juns Bank-Test"), ns.IsBankAlt("Juns Thewise-Test"), ns.IsBankAlt("Juns"))
ns.SetBankAlt("Juns Bank-Test", false) print("off", ns.IsBankAlt("Juns Bank-Test"))
print("OK")]])
loadstring(s)(arg[1])
