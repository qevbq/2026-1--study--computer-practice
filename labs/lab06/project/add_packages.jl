#!/usr/bin/env julia
## add_packages.jl — пакеты лабораторной работы №6 (непрерывное и дискретное время)
using Pkg
Pkg.activate(".")

ENV["GKSwstype"] = "nul"
ENV["MPLBACKEND"] = "Agg"

## Пакеты из раздела 6.2 и сборки literate.
## @ode_def для модели Лотки–Вольтерры даёт ParameterizedFunctions.
packages = [
    "DrWatson",
    "Literate",
    "IJulia",
    "DifferentialEquations",
    "ParameterizedFunctions",
    "Plots",
]

println("Установка пакетов лабораторной работы №6...")
Pkg.add(packages)
println("\nВсе пакеты установлены.")
println("Для проверки: using DifferentialEquations, Plots")
