% Converted from MATLAB Live Script (optimum_project2.mlx) to plain .m for readability on GitHub.
clc; clear; close all;
% SECTION 1>>> input data
% Experimental data from Project
Y_meas = [201.49; 197.09; 189.19; 179.04; 184.85; ...
          197.65; 205.21; 207.72; 206.82; 203.47; ...
          198.52; 200.10; 209.57; 216.82; 220.68];
% Data obtained from an inner wall temperature of 250 (C) and zero heat flux
T0 = [523.1962;523.2031;523.22;...
    523.2386;523.2349;523.2256;523.2059;...
    523.1939;523.192;523.1965;523.1956;...
    523.1909;523.1776;523.1661;523.1598]; 

% Data obtained from an inner wall temperature of 0 (C) and 10000 heatflux
% Left
X_L = [327.38806;329.6785;333.64291;...
    336.77371;314.26993;296.12909;284.52951;...
    278.50534;275.69833;274.48343;...
    274.01572;273.86981;273.69055;273.47971;273.36356];

% Data obtained from an inner wall temperature of 0 (C) and 10000 heat flux
% Top
X_T = [284.65344;291.31296;305.49286;...
    326.07568;336.13141;331.96964;328.48022;...
    327.27795;328.4776;331.9614;336.11365;...
    326.06015;305.48074;291.30579;284.6488];

% Data obtained from an inner wall temperature of 0 (C) and 10000 heat flux
% Right
X_R = [273.37048;273.48856;273.70395;...
    273.88739;274.03314;274.49902;275.7085;...
    278.51236;284.53931;296.14597;314.2807;...
    336.77206;333.63681;329.67267;327.38269];
% Converting Celsius to Kelvin
T0 = T0 - 273.15; 

X_L = X_L - 273.15;
X_T = X_T - 273.15;
X_R = X_R - 273.15;

% To neutralize a large heat flux
q_applied = 10000; % The heat flux applied in Fluent
X_L = X_L / q_applied;
X_T = X_T / q_applied;
X_R = X_R / q_applied;
%   Sensitivity Coefficient Matrix
X = [X_L, X_T, X_R];

% SECTION 2: INITIALIZATION 
q = [0; 0; 0];          %  (Zero Guess)
max_iter = 200;         % Max iter
tol = 1e-9;             % Gradient Tolerance
S_history = [];         % save obj_func
Grad_history = [];      % Save Gradeint 

fprintf('Starting CGM Optimization...\n');
fprintf('%-10s %-15s %-15s\n', 'Iter', 'Objective (S)', 'Norm(Grad)');
fprintf('--------------------------------------------------\n');

% SECTION 3: CGM OPTIMIZATION LOOP
for k = 1:max_iter
    
    %  Step A: Direct Problem Calculation 
    T_calc = T0 + X * q;
    
    % Step B: Residual Vector >>> (e = T - Y)
    residual = T_calc - Y_meas;
    
    %  Step C: Objective Function (S) >>>   S = sum((T - Y)^2)
    S = sum(residual.^2);
    S_history = [S_history; S];
    
    % Step D: Gradient Calculation (nabla S) >>>  g = 2 * X^T * (T - Y)
    grad = 2 * (X' * residual);
    norm_g = norm(grad);
    Grad_history = [Grad_history; norm_g];
    
    % Convergence Status
    fprintf('%-10d %-15.4e %-15.4e\n', k, S, norm_g);
    
    % Step E: Convergence Check 
    if norm_g < tol
        fprintf('--------------------------------------------------\n');
        fprintf('Converged at iteration %d\n', k);
        break;
    end
    
    % Step F: Conjugate Direction (d) 
    if k == 1
        gamma = 0;
        d = -grad;
    else
        % gamma = (g_new . g_new) / (g_old . g_old)
        gamma = (grad' * grad) / (grad_old' * grad_old);
        
        % New Search Direction: d = -g + gamma * d_old
        d = -grad + gamma * d_old;
    end
    
    % Step G: Optimal Step Size (Lambda Star) ---
    % Lambda* = [(Y - T_old) . (X * d)] / ||X * d||^2
    
    Xd = X * d;                 
    numerator = -residual' * Xd; 
    denominator = Xd' * Xd;      
    
    lambda_star = numerator / denominator;
    
    % Step H: Update Unknowns (Fluxes) ---
    % q_new = q_old + lambda * d
    q = q + lambda_star * d;
    
    % Update values for the subsequent iteration
    grad_old = grad;
    d_old = d;
    
end

% SECTION 4: POST-PROCESSING & PLOTS
%  Part A.1: Final Optimized Fluxes ---
fprintf('\n================ FINAL RESULTS ================\n');
fprintf('Optimized Heat Flux Left  (q_L): %10.4f W/m^2\n', q(1));
fprintf('Optimized Heat Flux Top   (q_T): %10.4f W/m^2\n', q(2));
fprintf('Optimized Heat Flux Right (q_R): %10.4f W/m^2\n', q(3));

%  Part B: Sensitivity Matrix Condition ---
cond_X = cond(X);
fprintf('Sensitivity Matrix Condition Number: %10.2f\n', cond_X);

% Part A.2: Temperature Comparison 
T_wall_final = T0 + X * q;

fprintf('\n=========== TEMPERATURE COMPARISON (OPTIMAL VS MEASURED) ===========\n');
fprintf(' Sensor | Experimental (C) | Calculated (C) | Abs Error (C) | Error (%%)\n');
fprintf('--------------------------------------------------------------------\n');

total_pct_error = 0; % Average Erorr

for i = 1:15
    err_T = abs(Y_meas(i) - T_wall_final(i));
    err_pct = (err_T / Y_meas(i)) * 100;
    total_pct_error = total_pct_error + err_pct;
    
    fprintf('   %2d   |     %8.2f     |   %8.2f     |    %6.2f     |  %5.2f %%\n', ...
            i, Y_meas(i), T_wall_final(i), err_T, err_pct);
end

avg_err_pct = total_pct_error / 15;
fprintf('--------------------------------------------------------------------\n');
fprintf(' Average Temperature Error:                                 |  %5.2f %%\n', avg_err_pct);
fprintf('====================================================================\n');

%  Part C: Convergence Plots 
figure('Name', 'CGM Convergence History', 'Color', 'w', 'Position', [100 100 800 600]);
 
plot(1:length(S_history), S_history, '-ob', 'LineWidth', 2, 'MarkerSize', 5, 'MarkerFaceColor', 'b');
title('Objective Function Minimization (S)');
xlabel('Iteration'); ylabel('Sum of Squared Errors (S)');
grid on; set(gca, 'YScale', 'log'); 
 
plot(1:length(Grad_history), Grad_history, '-or', 'LineWidth', 2, 'MarkerSize', 5, 'MarkerFaceColor', 'r');
title('Gradient Norm Reduction');
xlabel('Iteration'); ylabel('|| Gradient ||');
grid on; set(gca, 'YScale', 'log');

%  Part A.3: Temperature Comparison Plot 
figure('Name', 'Temperature Match', 'Color', 'w', 'Position', [150 150 800 400]);
plot(1:15, Y_meas, 'bo-', 'LineWidth', 2, 'MarkerSize', 6, 'MarkerFaceColor', 'b');
hold on;
plot(1:15, T_wall_final, 'rs--', 'LineWidth', 2, 'MarkerSize', 6, 'MarkerFaceColor', 'r');
title('Comparison of Experimental and Calculated Temperatures');
xlabel('Sensor Number (1 to 15)');
ylabel('Temperature (^\circC)');
legend('Experimental Data (Measured)', 'Calculated Data (Optimal Flux)', 'Location', 'best');
grid on;
xticks(1:15);

% Part D: Nusselt Number Verification 
Pr = 0.71;           
rho = 1.225;         
mu = 1.7894e-5;      
k_air = 0.025;       
U_inf = 7;           
D = 0.2;             

Re = (rho * U_inf * D) / mu; 
fprintf('\n================ NUSSELT CALCULATION ================\n');
fprintf('Reynolds Number: %10.2f\n', Re);

% Attach Project
C_hilpert = 0.158;
m_hilpert = 0.66;

Nu_hilpert = C_hilpert * (Re^m_hilpert) * (Pr^(1/3));
h_hilpert = (Nu_hilpert * k_air) / D;

fprintf('Nusselt (Hilpert Correlation): %10.4f\n', Nu_hilpert);
fprintf('Conv. Coeff h (Hilpert):       %10.4f W/m^2.K\n', h_hilpert);

% محاسبه h تخمینی از نتایج بهینه‌سازی 
T_wall_avg = mean(T_wall_final);
q_avg = mean(q); 
T_inf = 15;

h_estimated = abs(q_avg / (T_wall_avg - T_inf));
Nu_estimated = (h_estimated * D) / k_air;

fprintf('-----------------------------------------------------\n');
fprintf('Estimated h (from CGM results): %10.4f W/m^2.K\n', h_estimated);
fprintf('Estimated Nusselt (from CGM):   %10.4f\n', Nu_estimated);
fprintf('=====================================================\n');
