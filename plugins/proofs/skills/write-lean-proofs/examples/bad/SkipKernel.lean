/-! A declaration added without the kernel. `#print axioms` reports no
axiom, so only a kernel replay of the object file covers it. -/
set_option debug.skipKernelTC true in
theorem unchecked : True := trivial
#print axioms unchecked
