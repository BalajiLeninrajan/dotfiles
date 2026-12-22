-- Greek and math by LaTeX name, which the emoji search lacks. Type "\" first in
-- the launcher. Enter copies the symbol and types it.
Name = "latex"
NamePretty = "Symbols"
Cache = true
FixedOrder = true
Action = 'v=$(cat); printf %s "$v" | wl-copy; sleep 0.2; wtype "$v"'

local symbols = [[
α alpha
β beta
γ gamma
δ delta
ε epsilon
ζ zeta
η eta
θ theta
ι iota
κ kappa
λ lambda
μ mu
ν nu
ξ xi
ο omicron
π pi
ρ rho
σ sigma
τ tau
υ upsilon
φ phi
χ chi
ψ psi
ω omega
Γ Gamma capital
Δ Delta capital
Θ Theta capital
Λ Lambda capital
Ξ Xi capital
Π Pi capital
Σ Sigma capital
Φ Phi capital
Ψ Psi capital
Ω Omega capital ohm
∞ infty infinity
± pm plus minus
× times multiply
÷ div divide
· cdot dot
° degree
√ sqrt root
∑ sum
∏ prod product
∫ int integral
∮ oint contour integral
∂ partial
∇ nabla grad
≠ neq not equal
≈ approx
≡ equiv
≅ cong
∼ sim
∝ propto proportional
≤ leq less equal
≥ geq greater equal
≪ ll much less
≫ gg much greater
∈ in element
∉ notin not element
∅ emptyset
∪ cup union
∩ cap intersection
⊂ subset
⊆ subseteq
⊃ supset
⊇ supseteq
∀ forall
∃ exists
∄ nexists not exists
¬ neg not
∧ land wedge and
∨ lor vee or
⊕ oplus xor
⊗ otimes tensor
⊥ bot perp
⊤ top
⊢ vdash proves
⊨ models
→ to rightarrow
← leftarrow gets
↔ leftrightarrow
↑ uparrow
↓ downarrow
↦ mapsto
⇒ implies Rightarrow
⇐ impliedby Leftarrow
⇔ iff
∴ therefore
∵ because
∎ qed
ℕ N naturals
ℤ Z integers
ℚ Q rationals
ℝ R reals
ℂ C complex
ℓ ell
ℏ hbar
† dagger
′ prime
⌊ lfloor
⌋ rfloor
⌈ lceil
⌉ rceil
⟨ langle
⟩ rangle
… dots ldots ellipsis
– endash
— emdash
]]

function GetEntries()
    local entries = {}
    for char, names in symbols:gmatch("(%S+) ([^\n]+)") do
        table.insert(entries, { Text = char .. "   " .. names, Value = char })
    end
    return entries
end
