#!/usr/bin/env julia
## add_packages.jl — пакеты лабораторной работы №8 (оптимизация)
using Pkg
Pkg.activate(".")

ENV["GKSwstype"] = "nul"
ENV["MPLBACKEND"] = "Agg"

## JuMP и Convex — модели, GLPK и SCS — решатели.
## XLSX читает stock_prices.xlsx, Images и FileIO — снимок для восстановления.
## Statistics, LinearAlgebra, Random и DelimitedFiles входят в поставку Julia.
packages = [
    "DrWatson",
    "Literate",
    "IJulia",
    "JuMP",
    "GLPK",
    "Convex",
    "SCS",
    "DataFrames",
    "CSV",
    "XLSX",
    "Plots",
    "FileIO",
    "ImageIO",
    "Images",
]

println("Установка пакетов лабораторной работы №8...")
Pkg.add(packages)
println("\nВсе пакеты установлены.")
println("Для проверки: using JuMP, GLPK, Convex, SCS")
