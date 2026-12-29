# Optimization Projects

Two thermal-systems optimization projects in MATLAB.

Coursework from Mechanical Engineering at the University of Tehran.

## Projects
- `Project/Project1.m` — **Gas turbine cycle optimization with a genetic algorithm**: maximizes net power output subject to a turbine inlet temperature (TIT) constraint, run over ambient temperatures of 5–35 °C and TIT values of 1300 K and 1400 K.
- `Project/optimum_project2.m` + `Project/OPT_project2.tex` — **Inverse heat transfer problem**: estimation of unknown surface heat fluxes on a square steel rod (internal condensing-steam channel at 250 °C, external cross-flow air at 15 °C) from 15 temperature measurements, using the conjugate gradient method. The report states convergence in four iterations, optimal fluxes of about −6858, −6131 and −3445 W/m² (left/top/right), and 1.31% average temperature prediction error, with a Nusselt-number check against the Hilpert correlation.

## Running
Run the `.m` files in MATLAB (the genetic-algorithm project needs the Global Optimization Toolbox). The report compiles with a standard LaTeX distribution (figures not included).

## Notes
`.m` files were converted from MATLAB Live Scripts (`.mlx`) so the code is readable on GitHub. Homework code by other students found in the same Drive folder was excluded.
