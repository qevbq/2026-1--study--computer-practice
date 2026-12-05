#!/usr/bin/env julia
## add_packages.jl — пакеты лабораторной работы №7 (введение в работу с данными)
using Pkg
Pkg.activate(".")

ENV["GKSwstype"] = "nul"
ENV["MPLBACKEND"] = "Agg"

## Пакеты из раздела 7.2 и заданий 7.4.
## Statistics и DelimitedFiles входят в поставку Julia и отдельно не ставятся.
packages = [
    "DrWatson",
    "Literate",
    "IJulia",
    "CSV",
    "DataFrames",
    "RDatasets",
    "FileIO",
    "ImageIO",
    "Plots",
    "Clustering",
    "NearestNeighbors",
    "MultivariateStats",
    "GLM",
    "BenchmarkTools",
]

println("Установка пакетов лабораторной работы №7...")
Pkg.add(packages)
println("\nВсе пакеты установлены.")
println("Для проверки: using CSV, DataFrames, Clustering, GLM")
