function example_usage()
% EXAMPLE_USAGE Demo data creation and launch script for ScoresExplorer.
%
% This script generates a synthetic spectral matrix X_demo in base workspace
% and launches ScoresExplorer so the matrix can be selected from the GUI.

    rng(42);

    nRows = 600;
    nVars = 250;
    x = 1:nVars;

    % Three smooth basis spectra
    b1 = exp(-0.5*((x - 55)/10).^2);
    b2 = 0.8 * exp(-0.5*((x - 130)/18).^2);
    b3 = 0.6 * exp(-0.5*((x - 205)/14).^2);

    basis = [b1; b2; b3];

    % Random nonnegative mixing coefficients
    C = rand(nRows, 3);
    C = C ./ max(sum(C, 2), eps);

    % Synthetic matrix with noise and baseline variation
    baseline = 0.03 * randn(nRows, 1) * linspace(-1, 1, nVars);
    noise = 0.02 * randn(nRows, nVars);
    X_demo = C * basis + baseline + noise;

    assignin('base', 'X_demo', X_demo);

    fprintf('Created base-workspace variable: X_demo (%d x %d)\n', size(X_demo,1), size(X_demo,2));
    fprintf('Launching ScoresExplorer...\n');

    ScoresExplorer;
end
