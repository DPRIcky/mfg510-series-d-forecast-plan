%% Load the forecasts and actual demand
classical = readtable('classical_forecasts.csv', 'TextType', 'string');
network = readtable('network_forecast.csv', 'TextType', 'string');
seriesD = readtable('MFG510_Group_Project_Series_D.csv', 'TextType', 'string');
actual = seriesD(end-5:end,:);

assert(isequal(actual.month, classical.month, network.month), ...
    'The three files must list July through December in the same order.');

%% Run the same model for each forecast
X_Regression = makePlan(classical.Regression);
X_DES = makePlan(classical.DES);
X_Network = makePlan(network.network_forecast);

%% Run it again with actual demand for the benchmark
[~, bestProfit] = makePlan(actual.demand);
fprintf('Best possible profit: $%.2f\n', bestProfit);

%% Put the three production schedules in one file
month = actual.month;
plans = table(month, X_Regression, X_DES, X_Network);
disp(plans)
writetable(plans, 'plans.csv');

function [production, profit] = makePlan(demand)
    months = numel(demand);

    cvx_begin quiet
        variables production(months) sales(months) inventory(months)
        maximize (40 * sum(sales) - 5 * sum(inventory))
        subject to
            0 <= production <= 680;
            0 <= sales <= demand;
            inventory >= 0;

            % July starts with zero inventory.
            inventory(1) == production(1) - sales(1);

            % Each later month starts with the previous month's leftovers.
            for month = 2:months
                inventory(month) == inventory(month-1) + production(month) - sales(month);
            end
    cvx_end

    assert(strcmp(cvx_status, 'Solved'), 'CVX status: %s', cvx_status);
    profit = cvx_optval;
end
