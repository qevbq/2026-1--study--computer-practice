ENV["GKSwstype"] = "nul"
ENV["MPLBACKEND"] = "Agg"

using DrWatson
@quickactivate "project"

using DifferentialEquations
using ParameterizedFunctions
using Plots

gr()
default(
    size = (720, 480),
    show = false,
    guidefont = font("DejaVu Sans", 11),
    titlefont = font("DejaVu Sans", 13),
    tickfont = font("DejaVu Sans", 9),
    legendfont = font("DejaVu Sans", 9),
)
if isdefined(Main, :IJulia) && IJulia.inited
    IJulia.display_dict(::Plots.Plot) = Dict{String,String}()
end

FIGDIR = projectname() == "project" ?
         joinpath(dirname(projectdir()), "report", "image") :
         joinpath(pwd(), "image")
mkpath(FIGDIR)

function saveplot(name)
    path = joinpath(FIGDIR, name)
    savefig(path)
    println("рисунок: ", name)
    return path
end

a = 0.98
f_exp(u, p, t) = a * u
u0 = 1.0
tspan = (0.0, 1.0)
prob = ODEProblem(f_exp, u0, tspan)
sol = solve(prob)

plot(
    sol,
    linewidth = 5,
    title = "Модель экспоненциального роста",
    xaxis = "Время",
    yaxis = "u(t)",
    label = "u(t)",
)
plot!(sol.t, t -> 1.0 * exp(a * t), lw = 3, ls = :dash, label = "Аналитическое решение")
saveplot("fig-6-1-exp.png")

err_default = maximum(abs.(sol.u .- exp.(a .* sol.t)))
println("узлов по умолчанию: ", length(sol.t))
println("максимальное отклонение от экспоненты: ", err_default)
println("u(1) численно: ", sol.u[end], ", аналитически: ", exp(a))

sol_tight = solve(prob, abstol = 1e-8, reltol = 1e-8)
println(sol_tight)
err_tight = maximum(abs.(sol_tight.u .- exp.(a .* sol_tight.t)))
println("узлов при 1e-8: ", length(sol_tight.t))
println("максимальное отклонение при 1e-8: ", err_tight)

plot(
    sol_tight,
    lw = 2,
    color = "black",
    title = "Модель экспоненциального роста",
    xaxis = "Время",
    yaxis = "u(t)",
    label = "Численное решение",
)
plot!(
    sol_tight.t,
    t -> 1.0 * exp(a * t),
    lw = 3,
    ls = :dash,
    color = "red",
    label = "Аналитическое решение",
)
saveplot("fig-6-2-exp-tol.png")

function lorenz!(du, u, p, t)
    σ, ρ, β = p
    du[1] = σ * (u[2] - u[1])
    du[2] = u[1] * (ρ - u[3]) - u[2]
    du[3] = u[1] * u[2] - β * u[3]
end

u0_l = [1.0, 0.0, 0.0]
p_l = (10.0, 28.0, 8 / 3)
tspan_l = (0.0, 100.0)
prob_l = ODEProblem(lorenz!, u0_l, tspan_l, p_l)
sol_l = solve(prob_l)
println("Лоренц, конец траектории: ", sol_l.u[end])
println("Лоренц, число узлов: ", length(sol_l.t))

plot(
    sol_l,
    idxs = (1, 2, 3),
    lw = 2,
    title = "Аттрактор Лоренца",
    xaxis = "x",
    yaxis = "y",
    zaxis = "z",
    legend = false,
)
saveplot("fig-6-3-lorenz.png")

plot(
    sol_l,
    idxs = (1, 2, 3),
    denseplot = false,
    lw = 1,
    title = "Аттрактор Лоренца",
    xaxis = "x",
    yaxis = "y",
    zaxis = "z",
    legend = false,
)
saveplot("fig-6-4-lorenz-sparse.png")

lv! = @ode_def LotkaVolterra begin
    dx = a * x - b * x * y
    dy = -c * y + d * x * y
end a b c d

u0_lv = [1.0, 1.0]
p_lv = (1.5, 1.0, 3.0, 1.0)
tspan_lv = (0.0, 10.0)
prob_lv = ODEProblem(lv!, u0_lv, tspan_lv, p_lv)
sol_lv = solve(prob_lv)
prey = [u[1] for u in sol_lv.u]
pred = [u[2] for u in sol_lv.u]
println("жертвы: минимум ", minimum(prey), ", максимум ", maximum(prey))
println("хищники: минимум ", minimum(pred), ", максимум ", maximum(pred))

plot(
    sol_lv,
    label = ["Жертвы" "Хищники"],
    color = "black",
    ls = [:solid :dash],
    title = "Модель Лотки — Вольтерры",
    xaxis = "Время",
    yaxis = "Размер популяции",
)
saveplot("fig-6-5-lv.png")

plot(
    sol_lv,
    idxs = (1, 2),
    color = "black",
    xaxis = "Жертвы",
    yaxis = "Хищники",
    legend = false,
    title = "Фазовый портрет",
)
saveplot("fig-6-6-lv-phase.png")

b_m = 0.4
c_m = 0.15
a_m = b_m - c_m
x0_m = 100.0
tspan_m = (0.0, 20.0)
f_m(x, p, t) = a_m * x
prob_m = ODEProblem(f_m, x0_m, tspan_m)
sol_m = solve(prob_m)
x_end_m = x0_m * exp(a_m * 20)
println("Мальтус, a = ", a_m)
println("численность в конце: ", sol_m.u[end], ", аналитически ", x_end_m)

plot(
    sol_m,
    lw = 2,
    label = "численное",
    title = "Модель Мальтуса",
    xaxis = "Годы",
    yaxis = "Численность",
)
plot!(sol_m.t, t -> x0_m * exp(a_m * t), lw = 2, ls = :dash, label = "аналитическое")
saveplot("fig-6-7-malthus.png")

anim = @animate for n in 1:40
    t = 20 * n / 40
    tt = range(0, t, length = 80)
    plot(
        tt,
        x0_m .* exp.(a_m .* tt),
        lw = 2,
        xlims = (0, 20),
        ylims = (0, x_end_m * 1.05),
        title = "Рост изолированной популяции",
        xaxis = "Годы",
        yaxis = "Численность",
        label = "x(t)",
        legend = :topleft,
    )
end
gif(anim, joinpath(FIGDIR, "fig-6-7-malthus.gif"), fps = 12)
println("рисунок: fig-6-7-malthus.gif")

r_log = 0.6
K_log = 500.0
x0_log = 20.0
tspan_log = (0.0, 20.0)
f_log(x, p, t) = r_log * x * (1 - x / K_log)
prob_log = ODEProblem(f_log, x0_log, tspan_log)
sol_log = solve(prob_log)
println("логистика в конце 20 лет: ", sol_log.u[end])

plot(
    sol_log,
    lw = 2,
    label = "логистика",
    title = "Логистический рост",
    xaxis = "Годы",
    yaxis = "Численность",
)
hline!([K_log], ls = :dash, label = "ёмкость K")
saveplot("fig-6-8-logistic.png")

anim = @animate for n in 1:40
    t1 = 20 * n / 40
    prob_n = ODEProblem(f_log, x0_log, (0.0, t1))
    sol_n = solve(prob_n)
    plot(
        sol_n,
        lw = 2,
        xlims = (0, 20),
        ylims = (0, K_log * 1.1),
        title = "Выход численности на ёмкость",
        xaxis = "Годы",
        yaxis = "Численность",
        label = "x(t)",
        legend = :bottomright,
    )
    hline!([K_log], ls = :dash, label = "K")
end
gif(anim, joinpath(FIGDIR, "fig-6-8-logistic.gif"), fps = 12)
println("рисунок: fig-6-8-logistic.gif")

function sir!(du, u, p, t)
    β, ν = p
    s, i, r = u
    du[1] = -β * i * s
    du[2] = β * i * s - ν * i
    du[3] = ν * i
end

β_sir = 0.5
ν_sir = 0.1
u0_sir = [0.99, 0.01, 0.0]
tspan_sir = (0.0, 80.0)
prob_sir = ODEProblem(sir!, u0_sir, tspan_sir, (β_sir, ν_sir))
sol_sir = solve(prob_sir)
i_sir = [u[2] for u in sol_sir.u]
i_peak = maximum(i_sir)
t_peak = sol_sir.t[argmax(i_sir)]
println("SIR, пик больных: ", i_peak, " в момент ", t_peak)
println("SIR, переболевшие к концу: ", sol_sir.u[end][3])
println("SIR, сумма долей в конце: ", sum(sol_sir.u[end]))

plot(
    sol_sir,
    label = ["восприимчивые" "больные" "переболевшие"],
    title = "Модель SIR",
    xaxis = "Время",
    yaxis = "Доля популяции",
    legend = :right,
)
saveplot("fig-6-9-sir.png")

anim = @animate for n in 1:40
    t1 = 80 * n / 40
    sol_n = solve(ODEProblem(sir!, u0_sir, (0.0, t1), (β_sir, ν_sir)))
    plot(
        sol_n,
        label = ["восприимчивые" "больные" "переболевшие"],
        xlims = (0, 80),
        ylims = (0, 1),
        title = "Ход эпидемии SIR",
        xaxis = "Время",
        yaxis = "Доля",
        legend = :right,
    )
end
gif(anim, joinpath(FIGDIR, "fig-6-9-sir.gif"), fps = 12)
println("рисунок: fig-6-9-sir.gif")

function seir!(du, u, p, t)
    β, δ, γ, N = p
    s, e, i, r = u
    du[1] = -(β / N) * s * i
    du[2] = (β / N) * s * i - δ * e
    du[3] = δ * e - γ * i
    du[4] = γ * i
end

β_se = 0.5
δ_se = 0.2
γ_se = 0.1
N_se = 1.0
u0_se = [0.99, 0.0, 0.01, 0.0]
tspan_se = (0.0, 120.0)
prob_se = ODEProblem(seir!, u0_se, tspan_se, (β_se, δ_se, γ_se, N_se))
sol_se = solve(prob_se)
i_se = [u[3] for u in sol_se.u]
i_se_peak = maximum(i_se)
t_se_peak = sol_se.t[argmax(i_se)]
println("SEIR, пик больных: ", i_se_peak, " в момент ", t_se_peak)
println("SEIR, переболевшие к концу: ", sol_se.u[end][4])
println("SEIR, сумма долей: ", sum(sol_se.u[end]))

plot(
    sol_sir,
    idxs = (0, 2),
    lw = 2,
    label = "SIR, больные",
    title = "Пик больных: SIR и SEIR",
    xaxis = "Время",
    yaxis = "Доля больных",
    legend = :topright,
)
plot!(sol_se.t, i_se, lw = 2, ls = :dash, label = "SEIR, больные")
saveplot("fig-6-10-seir.png")

a_d = 2.0
c_d = 1.0
d_d = 5.0
X1s = (1 + c_d) / d_d
X2s = a_d * (1 - X1s) - 1
println("равновесие: ", (X1s, X2s))

using LinearAlgebra
J_d = [
    a_d - 2 * a_d * X1s - X2s  -X1s
    d_d * X2s                  -c_d + d_d * X1s
]
λ_d = eigvals(J_d)
println("модули собственных чисел: ", abs.(λ_d))

function step_lv(X, a, c, d)
    x1, x2 = X
    return [
        a * x1 * (1 - x1) - x1 * x2,
        -c * x2 + d * x1 * x2,
    ]
end

orbit = [[0.25, 0.05]]
for _ in 1:80
    push!(orbit, step_lv(orbit[end], a_d, c_d, d_d))
end
xs = [v[1] for v in orbit]
ys = [v[2] for v in orbit]
println("после 80 шагов: ", orbit[end])
println("расстояние до равновесия: ", hypot(orbit[end][1] - X1s, orbit[end][2] - X2s))

plot(
    xs,
    ys,
    lw = 1.5,
    marker = :circle,
    ms = 2,
    label = "итерации",
    title = "Дискретная модель Лотки — Вольтерры",
    xaxis = "жертвы",
    yaxis = "хищники",
)
scatter!([X1s], [X2s], ms = 6, label = "равновесие")
saveplot("fig-6-11-discrete.png")

α_s = 0.3
β_s = 0.02
u0_s = [20.0, 8.0]
tspan_s = (0.0, 10.0)

function select!(du, u, p, t)
    α, β = p
    x, y = u
    du[1] = α * x - β * x * y
    du[2] = α * y - β * x * y
end

prob_s = ODEProblem(select!, u0_s, tspan_s, (α_s, β_s))
sol_s = solve(prob_s, Tsit5(), abstol = 1e-10, reltol = 1e-8)
println("отбор, конец: ", sol_s.u[end])
println("равновесие отбора: ", α_s / β_s)
println(
    "разность в конце: ",
    sol_s.u[end][1] - sol_s.u[end][2],
    ", по формуле ",
    (u0_s[1] - u0_s[2]) * exp(α_s * 10),
)

xx_s = [u[1] for u in sol_s.u]
yy_s = [max(u[2], 1e-8) for u in sol_s.u]
plot(
    sol_s.t,
    xx_s,
    lw = 2,
    label = "вид x",
    yscale = :log10,
    title = "Конкурентный отбор",
    xaxis = "Время",
    yaxis = "Численность",
    legend = :right,
)
plot!(sol_s.t, yy_s, lw = 2, label = "вид y")
saveplot("fig-6-12-select.png")

plot(
    xx_s,
    yy_s,
    lw = 2,
    xscale = :log10,
    yscale = :log10,
    legend = false,
    title = "Фазовый портрет отбора",
    xaxis = "вид x",
    yaxis = "вид y",
)
scatter!([α_s / β_s], [α_s / β_s], label = "равновесие")
saveplot("fig-6-12-select-phase.png")

anim = @animate for n in 1:40
    t1 = 10 * n / 40
    sol_n = solve(
        ODEProblem(select!, u0_s, (0.0, t1), (α_s, β_s)),
        Tsit5(),
        abstol = 1e-10,
        reltol = 1e-8,
    )
    plot(
        sol_n.t,
        [u[1] for u in sol_n.u],
        lw = 2,
        label = "вид x",
        xlims = (0, 10),
        ylims = (1e-6, 400),
        yscale = :log10,
        title = "Один вид вытесняет другой",
        xaxis = "Время",
        yaxis = "Численность",
        legend = :right,
    )
    plot!(sol_n.t, [max(u[2], 1e-8) for u in sol_n.u], lw = 2, label = "вид y")
end
gif(anim, joinpath(FIGDIR, "fig-6-12-select.gif"), fps = 12)
println("рисунок: fig-6-12-select.gif")

ω0 = 2.0
x0_h = 1.0
y0_h = 0.0
tspan_h = (0.0, 12.0)

function harm!(du, u, p, t)
    ω = p
    du[1] = u[2]
    du[2] = -ω^2 * u[1]
end

prob_h = ODEProblem(harm!, [x0_h, y0_h], tspan_h, ω0)
sol_h = solve(prob_h)
x_num = [u[1] for u in sol_h.u]
x_an = cos.(ω0 .* sol_h.t)
println("осциллятор, максимальное отклонение: ", maximum(abs.(x_num .- x_an)))

plot(
    sol_h.t,
    x_num,
    lw = 2,
    label = "численное",
    title = "Гармонический осциллятор",
    xaxis = "Время",
    yaxis = "x(t)",
)
plot!(sol_h.t, x_an, lw = 2, ls = :dash, label = "аналитическое")
saveplot("fig-6-13-osc.png")

plot(
    sol_h,
    idxs = (1, 2),
    lw = 2,
    legend = false,
    title = "Фазовый портрет осциллятора",
    xaxis = "x",
    yaxis = "скорость",
)
saveplot("fig-6-13-osc-phase.png")

anim = @animate for n in 1:48
    t1 = 12 * n / 48
    tt = range(0, t1, length = 100)
    plot(
        tt,
        cos.(ω0 .* tt),
        lw = 2,
        xlims = (0, 12),
        ylims = (-1.2, 1.2),
        title = "Колебание без потерь",
        xaxis = "Время",
        yaxis = "x(t)",
        legend = false,
    )
end
gif(anim, joinpath(FIGDIR, "fig-6-13-osc.gif"), fps = 12)
println("рисунок: fig-6-13-osc.gif")

γ = 0.25
ω_d = sqrt(ω0^2 - γ^2)
B_d = γ * x0_h / ω_d

function damp!(du, u, p, t)
    γp, ω = p
    du[1] = u[2]
    du[2] = -2 * γp * u[2] - ω^2 * u[1]
end

prob_d = ODEProblem(damp!, [x0_h, y0_h], tspan_h, (γ, ω0))
sol_d = solve(prob_d)
x_d = [u[1] for u in sol_d.u]
x_d_an = exp.(-γ .* sol_d.t) .* (x0_h .* cos.(ω_d .* sol_d.t) .+ B_d .* sin.(ω_d .* sol_d.t))
println("затухание, максимальное отклонение: ", maximum(abs.(x_d .- x_d_an)))
println("смещение в конце: ", sol_d.u[end][1])

plot(
    sol_d.t,
    x_d,
    lw = 2,
    label = "численное",
    title = "Затухающие колебания",
    xaxis = "Время",
    yaxis = "x(t)",
)
plot!(sol_d.t, x_d_an, lw = 2, ls = :dash, label = "аналитическое")
saveplot("fig-6-14-damped.png")

plot(
    sol_d,
    idxs = (1, 2),
    lw = 2,
    legend = false,
    title = "Фазовый портрет с потерями",
    xaxis = "x",
    yaxis = "скорость",
)
saveplot("fig-6-14-damped-phase.png")

anim = @animate for n in 1:48
    t1 = 12 * n / 48
    sol_n = solve(ODEProblem(damp!, [x0_h, y0_h], (0.0, t1), (γ, ω0)))
    plot(
        sol_n,
        idxs = (1, 2),
        lw = 2,
        xlims = (-1.2, 1.2),
        ylims = (-2.5, 2.5),
        title = "Спираль к покою",
        xaxis = "x",
        yaxis = "скорость",
        legend = false,
    )
end
gif(anim, joinpath(FIGDIR, "fig-6-14-damped.gif"), fps = 12)
println("рисунок: fig-6-14-damped.gif")

println("Готово. Рисунки: ", FIGDIR)
