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

P = CSV.read(joinpath(DATADIR, "programminglanguages.csv"), DataFrame)
P.language = strip.(P.language)
println("строк в перечне языков: ", nrow(P))
println("первые строки:")
println(first(P, 5))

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

function language_created_year_v2(P, language::String)
    loc = findfirst(lowercase.(string.(P[:, 2])) .== lowercase(language))
    return P[loc, 1]
end

println("julia без учёта регистра: ", language_created_year_v2(P, "julia"))

Tx = readdlm(joinpath(DATADIR, "programminglanguages.csv"), ',')
CSV.write(joinpath(OUTDIR, "programming_languages_data2.csv"), P)
writedlm(joinpath(OUTDIR, "programming_languages_data.txt"), Tx, ',')
writedlm(joinpath(OUTDIR, "programming_languages_data2.txt"), Tx, '-')
P_new_delim = readdlm(joinpath(OUTDIR, "programming_languages_data2.txt"), '-')
println("повторное чтение, размер: ", size(P_new_delim))
println("первая строка копии: ", P_new_delim[1, :])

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

df = DataFrame(year = P[:, 1], language = P[:, 2])
println("столбец year, первые значения: ", first(df[!, :year], 5))
println("тот же столбец по номеру: ", first(df[!, 1], 5))
println(describe(df))

iris = dataset("datasets", "iris")
println(typeof(iris))
println("размер iris: ", size(iris))
println(describe(iris))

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

X1 = load(joinpath(DATADIR, "julialogo.png"))
println(typeof(X1))
println(size(X1))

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

price_by_type = combine(groupby(filter_houses, :type), :price => mean => :mean_price)
println(price_by_type)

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

Random.seed!(8)
x_long = repeat(1:100000, inner = 3)
y_long = 3 .+ x_long .+ 2 .* rand(length(x_long)) .- 1
println("размер длинной выборки: ", length(x_long))
@time a_long, b_long = find_best_fit(x_long, y_long)
println("длинная выборка, наклон и свободный член: ", a_long, ", ", b_long)
@btime find_best_fit($x_long, $y_long)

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
