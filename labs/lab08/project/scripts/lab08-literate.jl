# ## Оптимизация
#
# Пакеты `JuMP`, `GLPK`, `Convex`, `SCS`, `DataFrames`, `CSV`, `XLSX`,
# `Plots`, `FileIO`, `ImageIO` и `Images` стоят в окружении проекта:
# их ставит `add_packages.jl`. В методичке те же пакеты добавляют
# через `Pkg.add` при первом запуске.
#
# Рисунки пишутся в `report/image`. `GKSwstype=nul` отключает окно графика.
# `Statistics`, `LinearAlgebra`, `Random` и `DelimitedFiles` входят в поставку Julia.
# Графики строит бэкенд GR: вызов `pyplot()` из методички тянет Python и здесь не нужен.

ENV["GKSwstype"] = "nul"
ENV["MPLBACKEND"] = "Agg"

using DrWatson
@quickactivate "project"

using JuMP
using GLPK
using Convex
using SCS
using DataFrames
using CSV
using XLSX
using Plots
using FileIO
using ImageIO
using Images
using Statistics
using LinearAlgebra
using Random
using DelimitedFiles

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

DATADIR = projectname() == "project" ?
          datadir() :
          joinpath(dirname(pwd()), "project", "data")
OUTDIR = joinpath(DATADIR, "out")
mkpath(OUTDIR)

function saveplot(p, name)
    path = joinpath(FIGDIR, name)
    savefig(p, path)
    println("рисунок: ", name)
    return path
end

function saveimg(img, name)
    path = joinpath(FIGDIR, name)
    save(path, img)
    println("рисунок: ", name)
    return path
end

# Решатель печатает свой журнал. Для отчёта достаточно статуса и значения цели.
function solve_jump!(model)
    set_silent(model)
    optimize!(model)
    return termination_status(model)
end

# ## Линейное программирование (8.2.1)
#
# Минимизируется $12x + 20y$ при $6x + 8y \ge 100$, $7x + 12y \ge 120$,
# $x \ge 0$, $y \ge 0$. Статус `OPTIMAL` значит, что решатель нашёл оптимум.

model = Model(GLPK.Optimizer)
@variable(model, x >= 0)
@variable(model, y >= 0)
@constraint(model, 6x + 8y >= 100)
@constraint(model, 7x + 12y >= 120)
@objective(model, Min, 12x + 20y)
status_lp = solve_jump!(model)
println("линейная задача: ", status_lp)
println("x = ", value(x), ", y = ", value(y))
println("цель = ", objective_value(model))

# ## Векторные ограничения (8.2.2)
#
# Та же схема, но переменные собраны в вектор, ограничения записаны как
# $Ax = b$, цель — скалярное произведение $c^\top x$.

A = [1 1 9 5;
     3 5 0 8;
     2 0 6 13]
b = [7; 3; 5]
c = [1; 3; 5; 2]

vector_model = Model(GLPK.Optimizer)
@variable(vector_model, xv[1:4] >= 0)
@constraint(vector_model, A * xv .== b)
@objective(vector_model, Min, c' * xv)
status_vec = solve_jump!(vector_model)
println("векторная задача: ", status_vec)
println("x = ", value.(xv))
println("цель = ", objective_value(vector_model))

# ## Рацион (8.2.3)
#
# Индекс продукта — имя, а не номер. Так устроен `DenseAxisArray`.
# В таблице методички у гамбургера стоит 10 калорий, в массиве кода — 410.
# Взято 410: иначе ограничение 1800–2200 калорий сходится с другим набором.
# Переменные `buy` непрерывные, как в методичке: доля порции допустима.

foods = ["hamburger", "chicken", "hot dog", "fries", "macaroni",
         "pizza", "salad", "milk", "ice cream"]
categories = ["calories", "protein", "fat", "sodium"]

category_data = JuMP.Containers.DenseAxisArray(
    [1800 2200;
     91   Inf;
     0    65;
     0    1779],
    categories,
    ["min", "max"],
)
cost = JuMP.Containers.DenseAxisArray(
    [2.49, 2.89, 1.50, 1.89, 2.09, 1.99, 2.49, 0.89, 1.59],
    foods,
)
food_data = JuMP.Containers.DenseAxisArray(
    [410 24 26 730;
     420 32 10 1190;
     560 20 32 1800;
     380 4 19 270;
     320 12 10 930;
     320 15 12 820;
     320 31 12 1230;
     100 8 2.5 125;
     330 8 10 180],
    foods,
    categories,
)

diet = Model(GLPK.Optimizer)
@variable(diet, category_data[k, "min"] <= nutrition[k = categories] <= category_data[k, "max"])
@variable(diet, buy[foods] >= 0)
@objective(diet, Min, sum(cost[f] * buy[f] for f in foods))
@constraint(diet, [k in categories],
    sum(food_data[f, k] * buy[f] for f in foods) == nutrition[k])
status_diet = solve_jump!(diet)
println("рацион: ", status_diet)
println("стоимость = ", objective_value(diet))
for f in foods
    q = value(buy[f])
    if q > 1e-6
        println("  ", f, ": ", round(q, digits = 4))
    end
end
println("калории = ", value(nutrition["calories"]),
        ", белки = ", value(nutrition["protein"]),
        ", жиры = ", value(nutrition["fat"]),
        ", соль = ", value(nutrition["sodium"]))

# ## Паспорта (8.2.4)
#
# Матрица лежит в `data/passport-index-matrix.csv`.
# В издании 2021 года безвизовый въезд кодировался как `VF` и `VOA`,
# а число дней приходило целым. В этом файле стоят полные слова
# `visa free` и `visa on arrival`, число дней записано строкой.
# Безвизовым считается число дней, значение `-1` (свой паспорт),
# `VF`, `VOA`, `visa free` и `visa on arrival`.
# `e-visa`, `EVW`, `covid ban`, `visa required` и `no admission` визу не снимают.
#
# Нужен самый короткий набор паспортов, которым покрывается каждая страна.

passportdata = CSV.read(joinpath(DATADIR, "passport-index-matrix.csv"), DataFrame)
cntr = string.(passportdata[!, 1])
ncountry = length(cntr)
println("стран в матрице паспортов: ", ncountry)

function visa_free(cell)
    if cell isa Number
        return cell == -1 || cell >= 0
    end
    s = strip(string(cell))
    if s in ("VF", "VOA", "visa free", "visa on arrival", "-1")
        return true
    end
    days = tryparse(Int, s)
    return days !== nothing && days >= 0
end

vf = Matrix{Int}(undef, ncountry, ncountry)
for i in 1:ncountry, j in 1:ncountry
    vf[i, j] = visa_free(passportdata[i, j + 1]) ? 1 : 0
end
println("безвизовых клеток, включая диагональ: ", sum(vf))

passport_model = Model(GLPK.Optimizer)
@variable(passport_model, pass[1:ncountry], Bin)
@constraint(passport_model, [j = 1:ncountry],
    sum(vf[i, j] * pass[i] for i in 1:ncountry) >= 1)
@objective(passport_model, Min, sum(pass))
status_pass = solve_jump!(passport_model)
chosen = cntr[findall(v -> v > 0.5, value.(pass))]
println("паспорта: ", status_pass)
println(objective_value(passport_model), " passports: ", join(chosen, ", "))

# ## Портфель (8.2.5)
#
# Файл `data/stock_prices.xlsx`, лист `Sheet2`: 13 недельных цен
# Microsoft, Facebook и Apple. Первый столбец — дата, в матрицу цен он не входит.
# Доходность недели — относительный прирост цены. Риск — ковариация доходностей.
# Минимизируется $x^\top \mathrm{cov}(R) x$ при сумме весов 1,
# ожидаемой доходности не ниже 0,02 и запрете коротких продаж.
# Капитал 1000.

# `XLSX.readtable` больше не раскладывается в `DataFrame` через `...`.
# Таблицу листа отдаёт `gettable`: в ней уже только цены MSFT, FB и AAPL.
prices = DataFrame(XLSX.gettable(XLSX.readxlsx(joinpath(DATADIR, "stock_prices.xlsx"))["Sheet2"]))
println("столбцы листа Sheet2: ", names(prices))
println("строк цен: ", nrow(prices))

p_msft = Float64.(prices[!, :MSFT])
p_fb = Float64.(prices[!, :FB])
p_aapl = Float64.(prices[!, :AAPL])
p_stock = plot(p_msft, label = "Microsoft", xlabel = "неделя", ylabel = "цена",
               title = "Цены акций", lw = 2)
plot!(p_stock, p_aapl, label = "Apple", lw = 2)
plot!(p_stock, p_fb, label = "Facebook", lw = 2)
saveplot(p_stock, "fig-8-1-stocks.png")

prices_matrix = hcat(p_msft, p_fb, p_aapl)
M1 = prices_matrix[1:end-1, :]
M2 = prices_matrix[2:end, :]
R = (M2 .- M1) ./ M1
risk_matrix = cov(R)
println("матрица рисков положительно определена: ", isposdef(risk_matrix))
r = vec(mean(R, dims = 1))
println("средняя доходность MSFT, FB, AAPL: ", r)

xinv = Variable(length(r))
problem = minimize(quadform(xinv, risk_matrix),
                   [sum(xinv) == 1, r' * xinv >= 0.02, xinv >= 0])
solve!(problem, SCS.Optimizer; silent = true)
weights = vec(xinv.value)
println("статус портфеля: ", problem.status)
println("веса: ", weights)
println("сумма весов: ", sum(weights))
println("ожидаемая доходность: ", dot(r, weights))
money = weights .* 1000
println("Microsoft: ", money[1], ", Facebook: ", money[2], ", Apple: ", money[3])

p_port = bar(["Microsoft", "Facebook", "Apple"], money,
             legend = false, ylabel = "ден. ед.",
             title = "Вложение 1000", color = :steelblue)
saveplot(p_port, "fig-8-2-portfolio.png")

# ## Восстановление изображения (8.2.6)
#
# Исходный снимок — `data/khiam-small.jpg`, размер $283 \times 283$.
# 400 случайных пикселей закрашены чёрным. Известные пиксели — те,
# у которых яркость не ноль. Ищется матрица с наименьшей ядерной нормой,
# совпадающая с известными яркостями.
#
# Вызов `SCS.Optimizer(eps=1e-3, alpha=1.5)` относится к старому интерфейсу SCS.
# `Convex.solve!` больше не принимает допуски решателя. Допуск `eps_abs`
# выставляется на самом оптимизаторе, шаг `alpha` тоже.

Kref = load(joinpath(DATADIR, "khiam-small.jpg"))
println("размер снимка: ", size(Kref), ", тип пикселя: ", eltype(Kref))
saveimg(Kref, "fig-8-3-original.png")

Random.seed!(8)
K = collect(Kref)
pcount = length(K)
missingids = rand(1:pcount, 400)
K[missingids] .= zero(eltype(K))
saveimg(Gray.(K), "fig-8-4-damaged.png")

Y = Float64.(Gray.(K))
correctids = findall(Y[:] .!= 0)
println("известных пикселей: ", length(correctids), " из ", length(Y))

Ximg = Variable(size(Y))
img_problem = minimize(nuclearnorm(Ximg))
img_problem.constraints = vcat(img_problem.constraints, Ximg[correctids] == Y[correctids])
function scs_image()
    opt = SCS.Optimizer()
    MOI = SCS.MOI
    MOI.set(opt, MOI.RawOptimizerAttribute("eps_abs"), 1e-3)
    MOI.set(opt, MOI.RawOptimizerAttribute("eps_rel"), 1e-3)
    MOI.set(opt, MOI.RawOptimizerAttribute("alpha"), 1.5)
    return opt
end
solve!(img_problem, scs_image; silent = true)
restored = clamp.(Ximg.value, 0.0, 1.0)
refgray = Float64.(Gray.(Kref))
println("статус восстановления: ", img_problem.status)
println("ядерная норма: ", img_problem.optval)
println("норма отличия от исходного серого: ", norm(refgray - restored))
saveimg(Gray.(restored), "fig-8-5-restored.png")

# ## Задание 8.4.1. Линейная программа
#
# Максимизируется $x_1 + 2x_2 + 5x_3$ при
# $-x_1 + x_2 + 3x_3 \le -5$, $x_1 + 3x_2 - 7x_3 \le 10$,
# $0 \le x_1 \le 10$, $x_2 \ge 0$, $x_3 \ge 0$.

hw1 = Model(GLPK.Optimizer)
@variable(hw1, 0 <= x1 <= 10)
@variable(hw1, x2 >= 0)
@variable(hw1, x3 >= 0)
@constraint(hw1, -x1 + x2 + 3x3 <= -5)
@constraint(hw1, x1 + 3x2 - 7x3 <= 10)
@objective(hw1, Max, x1 + 2x2 + 5x3)
status_hw1 = solve_jump!(hw1)
println("8.4.1: ", status_hw1)
println("x1 = ", value(x1), ", x2 = ", value(x2), ", x3 = ", value(x3))
println("цель = ", objective_value(hw1))

# ## Задание 8.4.2. Та же задача в массивах
#
# Рекомендация методички записывает ограничения как $Ax = b$.
# В условии стоят неравенства, поэтому матричная запись — $Ax \le b$,
# а не равенство. Границы $x_1$ заданы отдельно.

Aineq = [-1.0 1.0 3.0;
          1.0 3.0 -7.0]
bineq = [-5.0, 10.0]
cmax = [1.0, 2.0, 5.0]

hw2 = Model(GLPK.Optimizer)
@variable(hw2, xh[1:3] >= 0)
@constraint(hw2, xh[1] <= 10)
@constraint(hw2, Aineq * xh .<= bineq)
@objective(hw2, Max, cmax' * xh)
status_hw2 = solve_jump!(hw2)
println("8.4.2: ", status_hw2)
println("x = ", value.(xh))
println("цель = ", objective_value(hw2))
println("расхождение целей 8.4.1 и 8.4.2: ",
        abs(objective_value(hw1) - objective_value(hw2)))

# ## Задание 8.4.3. Неотрицательный МНК
#
# Минимизируется $\|Ax - b\|_2^2$ при $x \ge 0$.
# Матрица $8 \times 5$ и вектор $b$ заданы случайно, зерно 8.
# В Convex квадрат евклидовой нормы — `sumsquares`.

Random.seed!(8)
Arand = randn(8, 5)
brand = randn(8)
xnn = Variable(5)
ls_problem = minimize(sumsquares(Arand * xnn - brand), xnn >= 0)
solve!(ls_problem, SCS.Optimizer; silent = true)
x_raw = vec(xnn.value)
# SCS держит неравенство лишь приближённо: мелкий минус порядка 1e-5 обнуляется.
x_ls = max.(x_raw, 0.0)
println("8.4.3 статус: ", ls_problem.status)
println("x до обнуления минуса: ", x_raw)
println("x = ", x_ls)
println("||Ax-b||^2 = ", sum(abs2, Arand * x_ls - brand))
println("минимальная компонента сырого x: ", minimum(x_raw))

# ## Задание 8.4.4. Рассадка по секциям
#
# 1000 заявок, 5 секций. В секции от 180 до 250 человек,
# в третьей ровно 220. Каждый слушатель отмечает три секции
# приоритетами 1, 2 и 3, остальные две получают 10000 и закрыты.
# Назначение минимизирует сумму приоритетов.
# Решатель — GLPK, модель — Convex, переменная двоичная.
# Зерно 8. Если случайная разметка не даёт допустимой рассадки,
# зерно сдвигается, пока рассадка не найдётся.

function draw_priorities(rng, npeople, nsec)
    pri = fill(10000, npeople, nsec)
    for i in 1:npeople
        secs = randperm(rng, nsec)[1:3]
        pri[i, secs] = randperm(rng, 3)
    end
    return pri
end

function seat_listeners(pri)
    npeople, nsec = size(pri)
    assign = Variable(npeople, nsec, BinVar)
    constraints = Constraint[sum(assign, dims = 2) == 1]
    for j in 1:nsec
        load = sum(assign[:, j])
        if j == 3
            push!(constraints, load == 220)
        else
            push!(constraints, load >= 180)
            push!(constraints, load <= 250)
        end
    end
    for i in 1:npeople, j in 1:nsec
        if pri[i, j] >= 10000
            push!(constraints, assign[i, j] == 0)
        end
    end
    seat = minimize(sum(pri .* assign), constraints)
    solve!(seat, GLPK.Optimizer; silent = true)
    return seat, assign
end

function find_seating(maxshift)
    for shift in 0:maxshift
        seed = 8 + shift
        pri = draw_priorities(MersenneTwister(seed), 1000, 5)
        problem, assign = seat_listeners(pri)
        if problem.status == Convex.MOI.OPTIMAL && assign.value !== nothing
            return seed, pri, problem, assign
        end
        println("зерно ", seed, ": ", problem.status)
    end
    error("допустимая рассадка не найдена")
end

seat_seed, priorities, seat_problem, seat_assign = find_seating(30)
chosen_seat = seat_assign.value
loads = vec(sum(chosen_seat, dims = 1))
priority_sum = sum(priorities .* chosen_seat)
function closed_assignments(chosen, pri)
    n = 0
    for i in 1:size(chosen, 1)
        j = findfirst(k -> chosen[i, k] > 0.5, 1:size(chosen, 2))
        if pri[i, j] >= 10000
            n += 1
        end
    end
    return n
end

println("8.4.4 статус: ", seat_problem.status, ", зерно ", seat_seed)
println("человек в секциях: ", loads)
println("сумма приоритетов: ", priority_sum)
println("назначений на закрытую секцию: ", closed_assignments(chosen_seat, priorities))

# ## Задание 8.4.5. План варки кофе
#
# Раф стоит 400, капучино 300. Раф берёт 40 г зёрен, 140 г молока и 5 г сахара.
# Капучино берёт 30 г зёрен и 120 г молока. Запас: 500 г зёрен, 2000 г молока,
# 40 г ванильного сахара. Сахар нужно израсходовать целиком.
# Число чашек целое: половину чашки не продают.

coffee = Model(GLPK.Optimizer)
@variable(coffee, raf >= 0, Int)
@variable(coffee, cap >= 0, Int)
@constraint(coffee, 40raf + 30cap <= 500)
@constraint(coffee, 140raf + 120cap <= 2000)
@constraint(coffee, 5raf == 40)
@objective(coffee, Max, 400raf + 300cap)
status_coffee = solve_jump!(coffee)
println("8.4.5: ", status_coffee)
println("раф = ", value(raf), ", капучино = ", value(cap))
println("выручка = ", objective_value(coffee))
println("зёрна = ", 40 * value(raf) + 30 * value(cap),
        ", молоко = ", 140 * value(raf) + 120 * value(cap),
        ", сахар = ", 5 * value(raf))
