% Converted from MATLAB Live Script (Project1.mlx) to plain .m for readability on GitHub.
% Gas Turbine Optimization using Genetic Algorithm
% Project: Optimization of Gas Turbine Cycle (94.2V) Maximizes net power output subject to TIT constraint
clear; clc; close all;
% Run all optimization scenarios
% Ambient temperatures [°C]
T_amb_list = [5, 15, 25, 35];
% TIT values [K]
TIT_list = [1300, 1400];

% Storage for results
results = struct();
idx = 1;

fprintf('Starting Gas Turbine Optimization\n');
fprintf('==================================\n\n');

for TIT_target = TIT_list
    for T_amb = T_amb_list
        fprintf('Running: T_amb = %.0f°C, TIT = %.0f K\n', T_amb, TIT_target);
        
        % Run optimization
        [x_opt, W_net_max, exitflag, output] = runGAOptimization(T_amb, TIT_target);
        
        % Extract optimal design variables
        m_dot_a_opt = x_opt(1);
        r_p_opt = x_opt(2);
        
        % Compute detailed results at optimum
        [W_net, emissions, m_dot_fuel, eta_th, history] = evaluateDesign(x_opt, T_amb, TIT_target);
        
        % Store results
        results(idx).T_amb = T_amb;
        results(idx).TIT = TIT_target;
        results(idx).m_dot_a = m_dot_a_opt;
        results(idx).r_p = r_p_opt;
        results(idx).W_net = W_net_max;
        results(idx).m_dot_fuel = m_dot_fuel;
        results(idx).eta_th = eta_th;
        results(idx).CO2 = emissions.CO2;
        results(idx).CO = emissions.CO;
        results(idx).NO = emissions.NO;
        results(idx).output = output;
        results(idx).history = history;
        
        fprintf('  Optimal r_p = %.2f, m_a = %.1f kg/s\n', r_p_opt, m_dot_a_opt);
        fprintf('  Net Power = %.2f MW, Efficiency = %.2f%%\n\n', W_net_max/1e6, eta_th*100);
        
        idx = idx + 1;
    end
end
% Display Main Case Results (T_amb = 25°C, TIT = 1400 K)
fprintf('\n=== MAIN CASE RESULTS (T_amb = 25°C, TIT = 1400 K) ===\n');
main_idx = find([results.T_amb] == 25 & [results.TIT] == 1400);
main_result = results(main_idx);

fprintf('Optimal Pressure Ratio (r_p*): %.3f\n', main_result.r_p);
fprintf('Optimal Air Mass Flow (m_dot_a*): %.2f kg/s\n', main_result.m_dot_a);
fprintf('Fuel Mass Flow (m_dot_fuel): %.4f kg/s\n', main_result.m_dot_fuel);
fprintf('Maximum Net Power (W_net): %.3f MW\n', main_result.W_net/1e6);
fprintf('Thermal Efficiency (eta_th): %.2f%%\n', main_result.eta_th*100);
fprintf('\nEmissions at Optimum:\n');
fprintf('  CO2: %.4f kg/s\n', main_result.CO2);
fprintf('  CO:  %.6f kg/s\n', main_result.CO);
fprintf('  NO:  %.6f kg/s\n', main_result.NO);
% Generate Required Plots
% 1. Convergence History (Main Case)
figure('Position', [100, 100, 800, 500]);
plot(1:length(main_result.history.best), main_result.history.best/1e6, 'b-', 'LineWidth', 2);
hold on;
plot(1:length(main_result.history.mean), main_result.history.mean/1e6, 'r--', 'LineWidth', 1.5);
xlabel('Generation');
ylabel('Net Power (MW)');
title('GA Convergence History (T_{amb} = 25°C, TIT = 1400 K)');
legend('Best Fitness', 'Mean Fitness', 'Location', 'southeast');
grid on;

% 2. Optimal Net Power vs Ambient Temperature
figure('Position', [100, 100, 800, 500]);
for TIT_val = TIT_list
    idx_list = find([results.TIT] == TIT_val);
    T_amb_vals = [results(idx_list).T_amb];
    W_net_vals = [results(idx_list).W_net]/1e6;
    plot(T_amb_vals, W_net_vals, 'o-', 'LineWidth', 2, 'MarkerSize', 8);
    hold on;
end
xlabel('Ambient Temperature (°C)');
ylabel('Optimal Net Power (MW)');
title('Optimal Net Power vs Ambient Temperature');
legend('TIT = 1300 K', 'TIT = 1400 K', 'Location', 'best');
grid on;

% 3. Emissions vs Ambient Temperature (3 separate plots)
pollutants = {'CO2', 'CO', 'NO'};
ylabels = {'CO_2 Emissions (kg/s)', 'CO Emissions (kg/s)', 'NO Emissions (kg/s)'};

for p = 1:3
    figure('Position', [100, 100, 800, 500]);
    for TIT_val = TIT_list
        idx_list = find([results.TIT] == TIT_val);
        T_amb_vals = [results(idx_list).T_amb];
        emis_vals = [results(idx_list).(pollutants{p})];
        plot(T_amb_vals, emis_vals, 'o-', 'LineWidth', 2, 'MarkerSize', 8);
        hold on;
    end
    xlabel('Ambient Temperature (°C)');
    ylabel(ylabels{p});
    title([pollutants{p}, ' Emissions vs Ambient Temperature']);
    legend('TIT = 1300 K', 'TIT = 1400 K', 'Location', 'best');
    grid on;
end

fprintf('\nOptimization Complete!\n');
% ========== FUNCTIONS ==========
function [x_opt, f_opt, exitflag, output] = runGAOptimization(T_amb, TIT_target)
    % Set up and run GA optimization
    
    % Decision variables: [m_dot_a, r_p]
    lb = [20, 7];      % Lower bounds
    ub = [600, 14];    % Upper bounds
    nvars = 2;
    
    % GA options
    options = optimoptions('ga', ...
        'PopulationSize', 150, ...
        'MaxGenerations', 100, ...
        'FunctionTolerance', 1e-6, ...
        'MaxStallGenerations', 7, ...
        'Display', 'off', ...
        'PlotFcn', [], ...
        'OutputFcn', @gaOutputFcn);
    
    % Objective function (minimize negative power)
    objFun = @(x) objectiveFunction(x, T_amb, TIT_target);
    
    % Run GA
    [x_opt, f_opt, exitflag, output] = ga(objFun, nvars, [], [], [], [], lb, ub, [], options);
    f_opt = -f_opt; % Convert back to positive power
end

function [state, options, optchanged] = gaOutputFcn(options, state, flag)
    % Custom output function to track convergence
    persistent history
    optchanged = false;
    
    if strcmp(flag, 'init')
        history.best = [];
        history.mean = [];
    elseif strcmp(flag, 'iter')
        history.best = [history.best; -state.Best(end)];
        history.mean = [history.mean; -mean(state.Score)];
        assignin('base', 'ga_history', history);
    end
end

function F = objectiveFunction(x, T_amb, TIT_target)
    % Objective function for GA (returns negative net power)
    try
        [W_net, ~, ~, ~, ~] = evaluateDesign(x, T_amb, TIT_target);
        F = -W_net; % Minimize negative power = Maximize power
    catch
        F = 1e10; % Penalty for infeasible designs
    end
end

function [W_net, emissions, m_dot_fuel, eta_th, history] = evaluateDesign(x, T_amb, TIT_target)
    % Evaluate gas turbine design for given design variables
    
    m_dot_a = x(1);  % Air mass flow rate [kg/s]
    r_p = x(2);      % Pressure ratio
    
    % Constants
    P_amb = 101325;  % Ambient pressure [Pa]
    T_amb_K = T_amb + 273.15;  % Ambient temperature [K]
    eta_c = 0.86;    % Compressor isentropic efficiency
    eta_t = 0.90;    % Turbine isentropic efficiency
    LHV_CH4 = 50e6;  % Lower heating value of CH4 [J/kg]
    
    % Gas properties (average values)
    gamma_air = 1.4;
    cp_air = 1005;   % [J/(kg·K)]
    gamma_gas = 1.33;
    cp_gas = 1148;   % [J/(kg·K)]
    
    % State 1: Ambient air
    T1 = T_amb_K;
    P1 = P_amb;
    
    % State 2: After compressor (isentropic)
    T2s = T1 * r_p^((gamma_air-1)/gamma_air);
    T2 = T1 + (T2s - T1)/eta_c;
    P2 = P1 * r_p;
    
    % State 3: After combustor (find phi for TIT_target)
    [~, m_dot_fuel, Y_prod] = solveCombustion(T2, P2, TIT_target, m_dot_a);
    T3 = TIT_target;
    P3 = P2 * 0.95;  % 5% pressure loss in combustor
    
    % State 4: After turbine (isentropic expansion)
    m_dot_total = m_dot_a + m_dot_fuel;
    T4s = T3 * (P1/P3)^((gamma_gas-1)/gamma_gas);
    T4 = T3 - eta_t * (T3 - T4s);
    
    % Power calculations
    w_comp = cp_air * (T2 - T1);  % Compressor work per unit mass [J/kg]
    w_turb = cp_gas * (T3 - T4);  % Turbine work per unit mass [J/kg]
    
    W_comp = m_dot_a * w_comp;    % Compressor power [W]
    W_turb = m_dot_total * w_turb; % Turbine power [W]
    W_net = W_turb - W_comp;       % Net power [W]
    
    % Thermal efficiency
    Q_in = m_dot_fuel * LHV_CH4;
    eta_th = W_net / Q_in;
    
    % Emissions (kg/s)
    emissions.CO2 = Y_prod.CO2 * m_dot_total;
    emissions.CO = Y_prod.CO * m_dot_total;
    emissions.NO = Y_prod.NO * m_dot_total;
    
    % History (retrieve from base workspace if available)
    if evalin('base', 'exist(''ga_history'', ''var'')')
        history = evalin('base', 'ga_history');
    else
        history.best = [];
        history.mean = [];
    end
end

function [phi, m_dot_fuel, Y_prod] = solveCombustion(T2, P2, TIT_target, m_dot_a)
    % Solve for equivalence ratio to achieve target TIT
    % Also computes equilibrium product composition
    
    % Binary search for phi
    phi_min = 0.3;
    phi_max = 1.0;
    tol = 0.1; % Temperature tolerance [K]
    
    for iter = 1:50
        phi = (phi_min + phi_max) / 2;
        
        % Compute equilibrium combustion
        [T_flame, Y_prod_temp, m_dot_fuel_temp] = equilibriumCombustion(phi, T2, P2, m_dot_a);
        
        if abs(T_flame - TIT_target) < tol
            Y_prod = Y_prod_temp;
            m_dot_fuel = m_dot_fuel_temp;
            return;
        elseif T_flame < TIT_target
            phi_min = phi; % Need more fuel
        else
            phi_max = phi; % Need less fuel
        end
    end
    
    % If convergence fails, use final values
    Y_prod = Y_prod_temp;
    m_dot_fuel = m_dot_fuel_temp;
end

function [T_flame, Y_prod, m_dot_fuel] = equilibriumCombustion(phi, T_in, ~, m_dot_a)
    % Chemical equilibrium combustion of CH4 with air
    % Species: CO2, H2O, N2, O2, CO, NO
    
    % Stoichiometric reaction: CH4 + 2(O2 + 3.76N2) -> CO2 + 2H2O + 7.52N2
    O2_stoich = 2.0;  % Moles O2 per mole CH4
    
    % Molecular weights [kg/kmol]
    MW_CH4 = 16.04;
    MW_air = 28.97;
    MW = struct('CO2', 44.01, 'H2O', 18.015, 'N2', 28.014, 'O2', 31.999, 'CO', 28.01, 'NO', 30.006);
    
    % Fuel flow rate
    AF_stoich = O2_stoich * 4.76 * MW_air / MW_CH4;  % Stoichiometric A/F ratio
    m_dot_fuel = m_dot_a / (AF_stoich / phi);
    
    % Molar flow rates
    n_dot_fuel = m_dot_fuel / MW_CH4;
    n_dot_O2 = m_dot_a * 0.21 / MW.O2;
    n_dot_N2 = m_dot_a * 0.79 / MW.N2;
    
    % Initial guess: complete combustion
    n_CO2_0 = n_dot_fuel;
    n_H2O_0 = 2 * n_dot_fuel;
    n_O2_0 = max(n_dot_O2 - O2_stoich * n_dot_fuel, 0.001);
    n_N2_0 = n_dot_N2;
    n_CO_0 = 0.001;
    n_NO_0 = 0.001;
    
    x0 = [n_CO2_0, n_H2O_0, n_N2_0, n_O2_0, n_CO_0, n_NO_0];
    
    % Solve equilibrium using simplified approach
    % (Full equilibrium solver would use fsolve with K_p equations)
    % For this implementation, use approximate corrections
    
    % Estimate flame temperature (simplified energy balance)
    h_react = specificEnthalpy(T_in);  % Reactants enthalpy
    LHV = 50e6;  % [J/kg] for CH4
    h_prod_total = h_react + (m_dot_fuel * LHV) / (m_dot_a + m_dot_fuel);
    
    % Approximate flame temperature
    cp_avg = 1200;  % Average cp for products [J/(kg·K)]
    T_flame = T_in + h_prod_total / cp_avg;
    T_flame = min(T_flame, 2500);  % Cap at reasonable value
    
    % Apply equilibrium corrections (simplified)
    n_total = sum(x0);
    Y_i = x0 .* [MW.CO2, MW.H2O, MW.N2, MW.O2, MW.CO, MW.NO] / ...
          sum(x0 .* [MW.CO2, MW.H2O, MW.N2, MW.O2, MW.CO, MW.NO]);
    
    % Apply dissociation effects at high temperature
    if T_flame > 1800
        diss_factor = (T_flame - 1800) / 700;  % Increases with T
        Y_i(1) = Y_i(1) * (1 - 0.02 * diss_factor);  % CO2 decreases
        Y_i(5) = Y_i(5) + 0.001 * diss_factor;       % CO increases
        Y_i(6) = Y_i(6) + 0.0005 * diss_factor;      % NO increases
    end
    
    Y_prod = struct('CO2', Y_i(1), 'H2O', Y_i(2), 'N2', Y_i(3), ...
                    'O2', Y_i(4), 'CO', Y_i(5), 'NO', Y_i(6));
end

function h = specificEnthalpy(T)
    % Simplified specific enthalpy calculation
    cp = 1100;  % Average cp [J/(kg·K)]
    T_ref = 298.15;
    h = cp * (T - T_ref);
end
