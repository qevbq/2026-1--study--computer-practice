# ## Введение в работу с данными
#
# Пакеты `CSV`, `DataFrames`, `RDatasets`, `FileIO`, `Clustering`,
# `NearestNeighbors`, `MultivariateStats`, `GLM` и `Plots`
# стоят в окружении проекта: их ставит `add_packages.jl`.
# В методичке те же пакеты добавляют через `Pkg.add` при первом запуске.
#
# Рисунки пишутся в `report/image`. `GKSwstype=nul` отключает окно графика.
# `Statistics` и `DelimitedFiles` входят в поставку Julia.

ENV["GKSwstype"] = "nul"
ENV["MPLBACKEND"] = "Agg"

using DrWatson
@quickactivate "project"

using CSV
using DataFrames
using DelimitedFiles
using Statistics
using RDatasets
using FileIO
using ImageIO
using Plots
import Plots: abline!
using Clustering
using NearestNeighbors
using MultivariateStats
using GLM
using BenchmarkTools
using LinearAlgebra
using Random
using Base.Threads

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

# ## Считывание и запись (7.2.1.1–7.2.1.2)
#
# Файл `programminglanguages.csv` — перечень языков и год создания
# (таблица JuliaAcademy, столбцы `year` и `language`).
# Год стоит в первом столбце, название — во втором, как в методичке.
# В исходном файле у части названий висит хвостовой пробел, его снимает `strip`.

P = CSV.read(joinpath(DATADIR, "programminglanguages.csv"), DataFrame)
P.language = strip.(P.language)
println("строк в перечне языков: ", nrow(P))
println("первые строки:")
println(first(P, 5))

# Год создания по точному названию. Если строки нет, `findfirst` даёт `nothing`,
# и обращение к строке падает: так методичка показывает вызов со строчной `julia`.

function language_created_year(P, language::String)
    loc = findfirst(P[:, 2] .== language)
    return P[loc, 1]
end

println("Python: ", language_created_year(P, "Python"))
println("Julia: ", language_created_year(P, "Julia"))
try
    println(language_created_year(P, "julia"))
catch err
    println("вызов со строчной julia: ", typeof(err))
end

# В методичке сравнение записано как `lowercase.(language)`.
# Точка над `lowercase` режет строку на символы, и с названиями она не сходится.
# Ниже сравнивается уже целиком приведённая к нижнему регистру строка.

function language_created_year_v2(P, language::String)
    loc = findfirst(lowercase.(string.(P[:, 2])) .== lowercase(language))
    return P[loc, 1]
end

println("julia без учёта регистра: ", language_created_year_v2(P, "julia"))

# Построчное чтение тем же разделителем и запись копий в `data/out`.

Tx = readdlm(joinpath(DATADIR, "programminglanguages.csv"), ',')
CSV.write(joinpath(OUTDIR, "programming_languages_data2.csv"), P)
writedlm(joinpath(OUTDIR, "programming_languages_data.txt"), Tx, ',')
writedlm(joinpath(OUTDIR, "programming_languages_data2.txt"), Tx, '-')
P_new_delim = readdlm(joinpath(OUTDIR, "programming_languages_data2.txt"), '-')
println("повторное чтение, размер: ", size(P_new_delim))
println("первая строка копии: ", P_new_delim[1, :])

# ## Словарь год → языки (7.2.1.3)
#
# Ключ — год, значение — все языки, созданные в этом году.

dict = Dict{Integer,Vector{String}}()
for i in 1:size(P, 1)
    year = P[i, 1]
    lang = String(P[i, 2])
    if year in keys(dict)
        dict[year] = push!(dict[year], lang)
    else
        dict[year] = [lang]
    end
end

println("языки 2003 года: ", dict[2003])
println("число лет в словаре: ", length(dict))

# ## Столбцы DataFrame (7.2.1.4)
#
# Имена заголовков — символы. `df.year` и `df[!, :year]` — один и тот же столбец.
# В текущем DataFrames.jl запись `df[1]` — это первая строка, а не первый столбец.
# Столбец по номеру берётся как `df[!, 1]`.

df = DataFrame(year = P[:, 1], language = P[:, 2])
println("столбец year, первые значения: ", first(df[!, :year], 5))
println("тот же столбец по номеру: ", first(df[!, 1], 5))
println(describe(df))

# ## Набор iris из RDatasets (7.2.1.5)
#
# `dataset` возвращает `DataFrame`. Четыре числовых столбца — размеры чашелистика
# и лепестка, пятый — вид.

iris = dataset("datasets", "iris")
println(typeof(iris))
println("размер iris: ", size(iris))
println(describe(iris))

# ## Пропуски (7.2.1.6)
#
# `missing` отравляет сложение: `missing + 1` остаётся `missing`.
# `mean` по вектору с пропуском тоже даёт `missing`, а не ошибку.
# Среднее по известным калориям считает `mean(skipmissing(...))`.

a = missing
println(typeof(a))
println("missing + 1 = ", a + 1)

foods = ["apple", "cucumber", "tomato", "banana"]
calories = [missing, 47, 22, 105]
println(typeof(calories))
println("mean с пропуском: ", mean(calories))
println("mean без пропуска: ", mean(skipmissing(calories)))

prices_food = [0.85, 1.6, 0.8, 0.6]
dataframe_calories = DataFrame(item = foods, calories = calories)
dataframe_prices = DataFrame(item = foods, price = prices_food)
DF = innerjoin(dataframe_calories, dataframe_prices, on = :item)
println(DF)

# ## Изображение через FileIO (7.2.1.7)
#
# `load` читает PNG в массив цветов. Размер — высота и ширина в пикселях.

X1 = load(joinpath(DATADIR, "julialogo.png"))
println(typeof(X1))
println(size(X1))

# ## Цены домов в Сакраменто (7.2.2.1)
#
# Файл `houses.csv` — сделки из выборки Sacramento real estate transactions:
# улица, город, индекс, тип, площадь `sq__ft`, цена, широта и долгота.
# Нулевая площадь — пустой участок или пропуск. На графике цены такие точки
# сидят на оси и не относятся к площади дома.

houses = CSV.read(joinpath(DATADIR, "houses.csv"), DataFrame)
println("сделок: ", nrow(houses))
println("столбцы: ", names(houses))

p_raw = scatter(
    houses[!, :sq__ft],
    houses[!, :price],
    markersize = 3,
    legend = false,
    xlabel = "Площадь, кв. фут",
    ylabel = "Цена",
    title = "Цены и площадь, вместе с нулевой площадью",
)
saveplot(p_raw, "fig-7-1-price.png")

filter_houses = houses[houses[!, :sq__ft] .> 0, :]
println("сделок с ненулевой площадью: ", nrow(filter_houses))

p_flt = scatter(
    filter_houses[!, :sq__ft],
    filter_houses[!, :price],
    markersize = 3,
    legend = false,
    xlabel = "Площадь, кв. фут",
    ylabel = "Цена",
    title = "Цены домов с ненулевой площадью",
)
saveplot(p_flt, "fig-7-2-price-filtered.png")

# `by` из старого DataFrames заменён на `combine` по группам.

price_by_type = combine(groupby(filter_houses, :type), :price => mean => :mean_price)
println(price_by_type)

# Кластеры по широте и долготе. `kmeans` ждёт матрицу признак × объект,
# поэтому таблица транспонируется. Число кластеров — число разных индексов,
# как в методичке. Метки кластеров зависят от начального центра, поэтому
# перед запуском фиксируется зерно.

Random.seed!(7)
Xgeo = Matrix{Float64}(filter_houses[:, [:latitude, :longitude]])'
kzip = length(unique(filter_houses[!, :zip]))
println("почтовых индексов, они же число кластеров: ", kzip)
C = kmeans(Xgeo, kzip)
println("стоимость разбиения: ", C.totalcost)

df_cl = DataFrame(
    cluster = C.assignments,
    city = filter_houses[!, :city],
    latitude = filter_houses[!, :latitude],
    longitude = filter_houses[!, :longitude],
    zip = filter_houses[!, :zip],
)

p_cl = plot(legend = false, xlabel = "Широта", ylabel = "Долгота", title = "Дома по кластеру k-средних")
for i in 1:kzip
    clustered_houses = df_cl[df_cl[!, :cluster] .== i, :]
    scatter!(
        p_cl,
        clustered_houses[!, :latitude],
        clustered_houses[!, :longitude],
        markersize = 3,
    )
end
saveplot(p_cl, "fig-7-3-clusters.png")

p_zip = plot(legend = false, xlabel = "Широта", ylabel = "Долгота", title = "Дома по почтовому индексу")
for uzip in unique(filter_houses[!, :zip])
    subs = filter_houses[filter_houses[!, :zip] .== uzip, :]
    scatter!(p_zip, subs[!, :latitude], subs[!, :longitude], markersize = 3)
end
saveplot(p_zip, "fig-7-4-zip.png")

# ## Ближайшие соседи (7.2.2.2)
#
# Дерево строится по тем же координатам. Для дома с номером 70 ищутся
# 10 ближайших, включая его самого. Города этих соседей печатаются ниже.

knearest = 10
id = 70
point = Xgeo[:, id]
kdtree = KDTree(Xgeo)
idxs, dists = knn(kdtree, point, knearest, true)
println("индексы соседей: ", idxs)
println("расстояния, градусы: ", dists)
println("города соседей: ", filter_houses[idxs, :city])

p_knn = scatter(
    filter_houses[!, :latitude],
    filter_houses[!, :longitude],
    markersize = 2,
    label = "все дома",
    xlabel = "Широта",
    ylabel = "Долгота",
    title = "Десять соседей выбранного дома",
)
scatter!(
    p_knn,
    filter_houses[idxs, :latitude],
    filter_houses[idxs, :longitude],
    markersize = 5,
    label = "соседи",
)
saveplot(p_knn, "fig-7-5-knn.png")

# ## Главные компоненты площади и цены (7.2.2.3)
#
# В методичке восстановление записано как `reconstruct(M, y)`, но `y` там не задан.
# Проекция на главные компоненты — `transform`, возврат в исходные оси — `reconstruct`.
# Берётся одна компонента: при двух компоненты восстановление совпало бы с точками.

F = Matrix{Float64}(filter_houses[:, [:sq__ft, :price]])'
M = fit(PCA, F; maxoutdim = 1)
scores = MultivariateStats.transform(M, F)
Xr = reconstruct(M, scores)
println("доля дисперсии первой компоненты: ", principalratio(M))

p_pca = scatter(
    F[1, :],
    F[2, :],
    markersize = 3,
    label = "сделки",
    xlabel = "Площадь, кв. фут",
    ylabel = "Цена",
    title = "Площадь и цена, одна главная компонента",
)
scatter!(p_pca, Xr[1, :], Xr[2, :], markersize = 2, label = "проекция")
saveplot(p_pca, "fig-7-6-pca.png")

# ## Прямая по средним и корреляции (7.2.2.4)
#
# Наклон $a = r s_y / s_x$, свободный член $b = \bar y - a \bar x$.
# Это обычная МНК-прямая для одной переменной.
# `abline!(наклон, свободный член)` рисует прямую $y = ax + b$
# и не экспортируется из `Plots`, поэтому вызывается как `Plots.abline!`.

function find_best_fit(xvals, yvals)
    meanx = mean(xvals)
    meany = mean(yvals)
    stdx = std(xvals)
    stdy = std(yvals)
    r = cor(xvals, yvals)
    a = r * stdy / stdx
    b = meany - a * meanx
    return a, b
end

Random.seed!(7)
xvals = repeat(1:0.5:10, inner = 2)
yvals = 3 .+ xvals .+ 2 .* rand(length(xvals)) .- 1
a_fit, b_fit = find_best_fit(xvals, yvals)
println("малая выборка, наклон и свободный член: ", a_fit, ", ", b_fit)

p_lin = scatter(
    xvals,
    yvals,
    color = :black,
    legend = false,
    xlabel = "x",
    ylabel = "y",
    title = "Прямая по корреляции",
)
plot!(p_lin, xvals, a_fit .* xvals .+ b_fit, linewidth = 2)
saveplot(p_lin, "fig-7-8-reg-line.png")

# Та же формула на длинной выборке. Время одной оценки печатает `@time`,
# устойчивую оценку времени — `@btime`.
# Сравнение с Python из методички требует `PyCall` и отдельный интерпретатор.
# Формула там та же, через `numpy.mean`, `numpy.std` и `numpy.corrcoef`.
# Здесь измеряется реализация на Julia.

Random.seed!(8)
x_long = repeat(1:100000, inner = 3)
y_long = 3 .+ x_long .+ 2 .* rand(length(x_long)) .- 1
println("размер длинной выборки: ", length(x_long))
@time a_long, b_long = find_best_fit(x_long, y_long)
println("длинная выборка, наклон и свободный член: ", a_long, ", ", b_long)
@btime find_best_fit($x_long, $y_long)

# ## Ирисы, k-средних (7.4.1)
#
# Четыре измерения цветка, три кластера по числу видов.
# На рисунке — длина и ширина лепестка. Совпадение с видом считается так:
# каждому кластеру назначается вид, который в нём чаще всего встречается.

Random.seed!(7)
iris_x = Matrix{Float64}(iris[:, 1:4])'
iris_km = kmeans(iris_x, 3)
println("стоимость разбиения iris: ", iris_km.totalcost)

species = string.(iris[!, :Species])
clusters_iris = iris_km.assignments

function majority_match(species, clusters)
    matched = 0
    for cl in 1:3
        members = species[clusters .== cl]
        counts = Dict{String,Int}()
        for name in members
            counts[name] = get(counts, name, 0) + 1
        end
        best = argmax(counts)
        matched += counts[best]
        println("кластер ", cl, ": чаще всего ", best, ", ", counts[best], " из ", length(members))
    end
    return matched
end

matched = majority_match(species, clusters_iris)
println("совпало с видом большинства: ", matched, " из ", nrow(iris))

p_iris = plot(
    legend = false,
    xlabel = "Длина лепестка",
    ylabel = "Ширина лепестка",
    title = "Ирисы, три кластера k-средних",
)
for cl in 1:3
    mask = clusters_iris .== cl
    scatter!(
        p_iris,
        iris[mask, :PetalLength],
        iris[mask, :PetalWidth],
        markersize = 4,
    )
end
saveplot(p_iris, "fig-7-9-iris.png")

# ## МНК для трёх факторов (7.4.2, часть 1)
#
# Наблюдения $y = X a_0 + \varepsilon$, матрица $X$ имеет размер $N \times 3$,
# свободного члена в генераторе нет.
# Подсказка методички — дописать столбец единиц и решить систему.
# Оценка
#
# $$\hat\beta = (Z^\top Z)^{-1} Z^\top y, \qquad Z = [1 \ X]$$
#
# минимизирует $\|y - Z\beta\|^2$. В Julia это левое деление `Z \ y`.
# Первый элемент — свободный член, он должен быть около нуля.
# Три остальных — около $a_0$.
#
# `llsq` с `bias=true` возвращает наклоны и свободный член в конце.
# `lm` из GLM по формуле `y ~ x1 + x2 + x3` тоже оценивает свободный член.

Random.seed!(11)
X = randn(1000, 3)
a0 = rand(3)
y = X * a0 .+ 0.1 .* randn(1000)
Z = hcat(ones(size(X, 1)), X)
beta_manual = Z \ y
println("истинный a0: ", a0)
println("МНК со столбцом единиц: ", beta_manual)

sol_llsq = llsq(X, y; bias = true)
println("llsq со свободным членом в конце: ", sol_llsq)
sol_nobias = llsq(X, y; bias = false)
println("llsq без свободного члена: ", sol_nobias)
println("отклонение llsq без свободного члена от a0: ", norm(sol_nobias .- a0))

df_ols = DataFrame(y = y, x1 = X[:, 1], x2 = X[:, 2], x3 = X[:, 3])
ols = lm(@formula(y ~ x1 + x2 + x3), df_ols)
println("GLM: ", coef(ols))
println(
    "расхождение ручной оценки и GLM: ",
    norm(beta_manual .- coef(ols)),
)

# ## Прямая на плоскости (7.4.2, часть 2)
#
# $y = 2x + \varepsilon$, $x$ равномерен на $[0, 1]$. Наклон должен быть около 2.

Random.seed!(13)
X2 = rand(100)
y2 = 2 .* X2 .+ 0.1 .* randn(100)
a2, b2 = find_best_fit(X2, y2)
println("часть 2, наклон и свободный член: ", a2, ", ", b2)

p_ols = scatter(
    X2,
    y2,
    legend = false,
    xlabel = "x",
    ylabel = "y",
    title = "График регрессии",
    markersize = 4,
)
Plots.abline!(p_ols, a2, b2, linewidth = 2)
saveplot(p_ols, "fig-7-10-ols.png")

# ## Биномиальная цена акции (7.4.3)
#
# За один шаг длины $h$ цена умножается на $u$ или на $d$:
#
# $$
# h = \frac{T}{n}, \quad
# u = \exp(rh + \sigma\sqrt{h}), \quad
# d = \exp(rh - \sigma\sqrt{h}), \quad
# p^* = \frac{e^{rh} - d}{u - d}.
# $$
#
# В тексте методички шаг записан как $T n$: черта дроби при выгрузке пропала.
# При $h = Tn$ множители $u$ и $d$ за один шаг уходят в бесконечность.
# Шаг дерева — доля года, $T/n$.
# Вверх цена идёт, если `rand()` меньше $p^*$.
#
# Пункт (d) повторяет пункт (a) с теми же числами. Те же параметры
# используются для десяти траекторий и для замера параллельной генерации.

function createPath(S::Float64, r::Float64, sigma::Float64, T::Float64, n::Int64)
    h = T / n
    u = exp(r * h + sigma * sqrt(h))
    d = exp(r * h - sigma * sqrt(h))
    pstar = (exp(r * h) - d) / (u - d)
    path = Vector{Float64}(undef, n + 1)
    path[1] = S
    for t in 1:n
        path[t + 1] = path[t] * (rand() < pstar ? u : d)
    end
    return path
end

function create_paths(npaths::Int, S, r, sigma, T, n)
    paths = Vector{Vector{Float64}}(undef, npaths)
    for i in 1:npaths
        paths[i] = createPath(S, r, sigma, T, n)
    end
    return paths
end

function create_paths_threaded(npaths::Int, S, r, sigma, T, n)
    paths = Vector{Vector{Float64}}(undef, npaths)
    @threads for i in 1:npaths
        paths[i] = createPath(S, r, sigma, T, n)
    end
    return paths
end

S0 = 100.0
Ttree = 1.0
nstep = 10_000
sigma = 0.3
rate = 0.08
println("потоков: ", nthreads())

Random.seed!(17)
path_one = createPath(S0, rate, sigma, Ttree, nstep)
println("одна траектория, конец: ", path_one[end])
println("минимум и максимум: ", extrema(path_one))

Random.seed!(17)
paths10 = create_paths(10, S0, rate, sigma, Ttree, nstep)
p_paths = plot(
    legend = false,
    xlabel = "Шаг",
    ylabel = "Цена",
    title = "Десять траекторий биномиальной цены",
)
for path in paths10
    plot!(p_paths, path, linewidth = 1)
end
saveplot(p_paths, "fig-7-11-paths.png")

nbatch = 200
create_paths(1, S0, rate, sigma, Ttree, nstep)
create_paths_threaded(1, S0, rate, sigma, Ttree, nstep)
t_seq = @elapsed create_paths(nbatch, S0, rate, sigma, Ttree, nstep)
t_par = @elapsed create_paths_threaded(nbatch, S0, rate, sigma, Ttree, nstep)
println("200 траекторий последовательно, секунды: ", t_seq)
println("200 траекторий в потоках, секунды: ", t_par)
