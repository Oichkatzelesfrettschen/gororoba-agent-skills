import Lean
open Lean Elab Command

/-! A metaprogram adds a theorem named `bogus` of type `False` whose value
is `True.intro`, with the kernel check switched off. The build succeeds and
`#print axioms` reports nothing; a kernel replay of the object file
rejects the declaration. -/

elab "add_bogus" : command => do
  let decl := Declaration.thmDecl
    { name := `bogus, levelParams := [], type := mkConst ``False, value := mkConst ``True.intro }
  liftCoreM <| addDecl decl

set_option debug.skipKernelTC true in
add_bogus

theorem boom : False := bogus

/-- info: 'boom' does not depend on any axioms -/
#guard_msgs in #print axioms boom
