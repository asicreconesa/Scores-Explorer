function ScoresExplorer()
% SCORESEXPLORER Interactive multi-ROI score explorer for spectral matrices.
%
% Authors: ScoresExplorer contributors
% Date Created: 2026-04-21
% License: MIT (see LICENSE file in submission package)
% Version: v1.1.0
% Repository: https://github.com/asicreconesa/Scores-Explorer
%
% Version history:
%   v1.1.0 - Same functionality as v1.0.0; added the GitHub repository link.
%   v1.0.0 - Initial release.
%
% Detailed description:
% ScoresExplorer() opens an interactive GUI to explore a 2D numeric matrix
% (rows = samples/pixels, columns = variables/wavelengths) available in the
% MATLAB base workspace. The GUI computes 2D scores (PCA when available,
% SVD fallback), supports up to three freehand ROIs on the score scatter,
% and shows the selected spectra for each ROI (all traces + ROI mean).
%
% Main features:
% 1) Lists valid numeric matrices from base workspace.
% 2) Displays score1 vs score2 scatter.
% 3) Freehand ROI1/ROI2/ROI3 selection on the scatter.
% 4) One spectra panel per ROI on the right.
% 5) Per-ROI clear and save-to-workspace actions.
%
% Example:
%   ScoresExplorer
%
% See also: pca, svd, inpolygon, uifigure

    app = struct();
    app.data = [];
    app.scores = [];
    app.selectedIdx = [];
    app.currentVarName = '';
    app.isUpdatingList = false;

    app.maxRoi = 3;
    app.roiIdx = cell(1, app.maxRoi);
    app.roiPoly = cell(1, app.maxRoi);
    app.roiColors = [ ...
        0.86 0.22 0.18; ...
        0.93 0.58 0.14; ...
        0.20 0.63 0.30];
    app.activeRoi = 1;

    app.baseScatterColor = [0.24 0.47 0.84];
    app.theme = struct( ...
        'bgPrimary', [0.91 0.92 0.93], ...
        'bgSecondary', [0.95 0.96 0.97], ...
        'bgTertiary', [0.92 0.94 0.96], ...
        'panelWhite', [0.98 0.99 1.00], ...
        'border', [0.87 0.90 0.94], ...
        'gridMajor', [0.78 0.82 0.88], ...
        'gridMinor', [0.88 0.91 0.95], ...
        'textPrimary', [0.12 0.16 0.23], ...
        'textSecondary', [0.39 0.45 0.54], ...
        'accent', [0.26 0.65 0.96], ...
        'accentSoft', [0.56 0.79 0.98], ...
        'btnNeutral', [0.94 0.96 0.98], ...
        'btnNeutralText', [0.28 0.34 0.42], ...
        'font', 'Segoe UI');

    app.isRoiArmed = false;
    app.isDrawing = false;
    app.freehandPoints = zeros(0, 2);
    app.freehandLine = gobjects(1);

    app.fig = uifigure( ...
        'Name', 'Scores Selector GUI', ...
        'Position', [100 100 1350 800], ...
        'Color', app.theme.bgPrimary);
    app.fig.CloseRequestFcn = @(~, ~) onCloseFigure();
    app.fig.WindowButtonDownFcn = @(~, ~) onFigureMouseDown();

    app.mainGrid = uigridlayout(app.fig, [3 1]);
    app.mainGrid.RowHeight = {76, 28, '1x'};
    app.mainGrid.ColumnWidth = {'1x'};
    app.mainGrid.Padding = [12 12 12 12];
    app.mainGrid.RowSpacing = 10;
    app.mainGrid.BackgroundColor = app.theme.bgPrimary;

    app.topPanel = uipanel(app.mainGrid, ...
        'BorderType', 'line', ...
        'BackgroundColor', app.theme.bgSecondary, ...
        'BorderColor', app.theme.border);
    app.topPanel.Layout.Row = 1;
    app.topPanel.Layout.Column = 1;

    app.ctrlGrid = uigridlayout(app.topPanel, [1 8]);
    app.ctrlGrid.RowHeight = {'1x'};
    app.ctrlGrid.ColumnWidth = {98, '1x', 96, 96, 96, 98, 98, '1.1x'};
    app.ctrlGrid.Padding = [10 8 10 8];
    app.ctrlGrid.ColumnSpacing = 8;
    app.ctrlGrid.BackgroundColor = app.theme.bgSecondary;

    app.varLabel = uilabel(app.ctrlGrid, ...
        'Text', 'Workspace:', ...
        'HorizontalAlignment', 'right', ...
        'FontWeight', 'bold', ...
        'FontName', app.theme.font, ...
        'FontSize', 13, ...
        'FontColor', app.theme.textSecondary);
    app.varLabel.Layout.Column = 1;

    app.varDropDown = uidropdown(app.ctrlGrid, ...
        'Items', {'<none>'}, ...
        'Value', '<none>', ...
        'ValueChangedFcn', @(~, ~) loadMatrixFromWorkspace());
    app.varDropDown.Layout.Column = 2;
    app.varDropDown.FontName = app.theme.font;
    app.varDropDown.FontSize = 12;
    app.varDropDown.BackgroundColor = app.theme.panelWhite;
    app.varDropDown.FontColor = app.theme.textPrimary;
    if isprop(app.varDropDown, 'DropDownOpeningFcn')
        app.varDropDown.DropDownOpeningFcn = @(~, ~) refreshWorkspaceList();
    end

    app.roiButtons = gobjects(1, app.maxRoi);
    app.roiButtons(1) = uibutton(app.ctrlGrid, ...
        'Text', 'ROI1', ...
        'ButtonPushedFcn', @(~, ~) armRoi(1));
    app.roiButtons(1).Layout.Column = 3;
    app.roiButtons(1).FontName = app.theme.font;
    app.roiButtons(1).FontWeight = 'bold';
    app.roiButtons(1).BackgroundColor = app.theme.btnNeutral;
    app.roiButtons(1).FontColor = app.theme.btnNeutralText;

    app.roiButtons(2) = uibutton(app.ctrlGrid, ...
        'Text', 'ROI2', ...
        'ButtonPushedFcn', @(~, ~) armRoi(2));
    app.roiButtons(2).Layout.Column = 4;
    app.roiButtons(2).FontName = app.theme.font;
    app.roiButtons(2).FontWeight = 'bold';
    app.roiButtons(2).BackgroundColor = app.theme.btnNeutral;
    app.roiButtons(2).FontColor = app.theme.btnNeutralText;

    app.roiButtons(3) = uibutton(app.ctrlGrid, ...
        'Text', 'ROI3', ...
        'ButtonPushedFcn', @(~, ~) armRoi(3));
    app.roiButtons(3).Layout.Column = 5;
    app.roiButtons(3).FontName = app.theme.font;
    app.roiButtons(3).FontWeight = 'bold';
    app.roiButtons(3).BackgroundColor = app.theme.btnNeutral;
    app.roiButtons(3).FontColor = app.theme.btnNeutralText;

    app.saveButton = uibutton(app.ctrlGrid, ...
        'Text', 'Save ROI', ...
        'ButtonPushedFcn', @(~, ~) saveActiveRoiDialog());
    app.saveButton.Layout.Column = 6;
    app.saveButton.FontName = app.theme.font;
    app.saveButton.FontWeight = 'bold';
    app.saveButton.BackgroundColor = app.theme.accent;
    app.saveButton.FontColor = [1 1 1];

    app.clearButton = uibutton(app.ctrlGrid, ...
        'Text', 'Clear ROI', ...
        'ButtonPushedFcn', @(~, ~) clearActiveRoi());
    app.clearButton.Layout.Column = 7;
    app.clearButton.FontName = app.theme.font;
    app.clearButton.FontWeight = 'bold';
    app.clearButton.BackgroundColor = app.theme.btnNeutral;
    app.clearButton.FontColor = app.theme.btnNeutralText;

    app.statusLabel = uilabel(app.ctrlGrid, ...
        'Text', 'Ready', ...
        'HorizontalAlignment', 'left', ...
        'FontName', app.theme.font, ...
        'FontSize', 12, ...
        'FontColor', app.theme.textSecondary, ...
        'BackgroundColor', app.theme.bgSecondary);
    app.statusLabel.Layout.Column = 8;

    app.summaryLabel = uilabel(app.mainGrid, ...
        'Text', '   ROI1: 0 pts | ROI2: 0 pts | ROI3: 0 pts | Sum across ROIs: 0 pts | Unique total: 0 pts', ...
        'HorizontalAlignment', 'left', ...
        'FontAngle', 'italic', ...
        'FontName', app.theme.font, ...
        'FontSize', 12, ...
        'FontColor', app.theme.textSecondary, ...
        'BackgroundColor', app.theme.bgSecondary);
    app.summaryLabel.Layout.Row = 2;
    app.summaryLabel.Layout.Column = 1;

    app.plotGrid = uigridlayout(app.mainGrid, [1 2]);
    app.plotGrid.RowHeight = {'1x'};
    app.plotGrid.ColumnWidth = {'2x', '1x'};
    app.plotGrid.Padding = [0 0 0 0];
    app.plotGrid.ColumnSpacing = 12;
    app.plotGrid.Layout.Row = 3;
    app.plotGrid.BackgroundColor = app.theme.bgPrimary;

    app.scorePanel = uipanel(app.plotGrid, ...
        'BorderType', 'line', ...
        'BackgroundColor', app.theme.bgTertiary, ...
        'BorderColor', app.theme.border);
    app.scorePanel.Layout.Column = 1;

    app.scoreGrid = uigridlayout(app.scorePanel, [1 1]);
    app.scoreGrid.RowHeight = {'1x'};
    app.scoreGrid.ColumnWidth = {'1x'};
    app.scoreGrid.Padding = [10 10 10 10];
    app.scoreGrid.RowSpacing = 0;
    app.scoreGrid.ColumnSpacing = 0;
    app.scoreGrid.BackgroundColor = app.theme.bgTertiary;

    app.scoreAx = uiaxes(app.scoreGrid);
    app.scoreAx.Layout.Column = 1;
    app.scoreAx.Layout.Row = 1;
    app.scoreAx.FontName = app.theme.font;
    app.scoreAx.FontSize = 12;
    app.scoreAx.Color = app.theme.panelWhite;
    app.scoreAx.Box = 'on';
    app.scoreAx.XColor = app.theme.textSecondary;
    app.scoreAx.YColor = app.theme.textSecondary;
    title(app.scoreAx, 'Scores 1 vs 2', 'Color', app.theme.textPrimary, 'FontWeight', 'bold');
    xlabel(app.scoreAx, 'Score 1', 'Color', app.theme.textSecondary);
    ylabel(app.scoreAx, 'Score 2', 'Color', app.theme.textSecondary);
    applyGridStyle(app.scoreAx);
    try
        app.scoreAx.Toolbar.Visible = 'off';
    catch
    end

    app.rightPanel = uipanel(app.plotGrid, ...
        'BorderType', 'line', ...
        'BackgroundColor', app.theme.bgTertiary, ...
        'BorderColor', app.theme.border);
    app.rightPanel.Layout.Column = 2;

    app.specGrid = uigridlayout(app.rightPanel, [app.maxRoi 1]);
    app.specGrid.RowHeight = repmat({'1x'}, 1, app.maxRoi);
    app.specGrid.ColumnWidth = {'1x'};
    app.specGrid.Padding = [10 10 10 10];
    app.specGrid.RowSpacing = 10;
    app.specGrid.ColumnSpacing = 0;
    app.specGrid.BackgroundColor = app.theme.bgTertiary;
    app.specAxes = gobjects(1, app.maxRoi);
    app.specRawLine = gobjects(1, app.maxRoi);
    app.specMeanLine = gobjects(1, app.maxRoi);
    app.specText = gobjects(1, app.maxRoi);

    for initSpecLoopIdx = 1:app.maxRoi
        ax = uiaxes(app.specGrid);
        ax.Layout.Row = initSpecLoopIdx;
        ax.Layout.Column = 1;
        ax.Color = app.theme.panelWhite;
        ax.Box = 'on';
        ax.FontName = app.theme.font;
        ax.FontSize = 11;
        ax.XColor = app.theme.textSecondary;
        ax.YColor = app.theme.textSecondary;
        applyGridStyle(ax);
        title(ax, '');
        xlabel(ax, '');
        ylabel(ax, '');

        hold(ax, 'on');
        app.specRawLine(initSpecLoopIdx) = line(ax, ...
            'XData', nan, ...
            'YData', nan, ...
            'LineWidth', 0.85, ...
            'Color', [0.7 0.7 0.7], ...
            'Visible', 'off');
        app.specMeanLine(initSpecLoopIdx) = line(ax, ...
            'XData', nan, ...
            'YData', nan, ...
            'LineWidth', 1.8, ...
            'Color', [0.2 0.2 0.2], ...
            'Visible', 'off');
        hold(ax, 'off');

        app.specText(initSpecLoopIdx) = text(ax, 0.5, 0.5, '', ...
            'Units', 'normalized', ...
            'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'middle', ...
            'FontName', app.theme.font, ...
            'Color', app.theme.textSecondary, ...
            'Visible', 'off');

        app.specAxes(initSpecLoopIdx) = ax;
    end

    hold(app.scoreAx, 'on');
    app.roiPatch = gobjects(1, app.maxRoi);
    for initPatchLoopIdx = 1:app.maxRoi
        app.roiPatch(initPatchLoopIdx) = patch(app.scoreAx, ...
            'XData', nan, ...
            'YData', nan, ...
            'FaceColor', app.roiColors(initPatchLoopIdx, :), ...
            'FaceAlpha', 0.13, ...
            'EdgeColor', app.roiColors(initPatchLoopIdx, :), ...
            'LineWidth', 1.2, ...
            'HitTest', 'off', ...
            'PickableParts', 'none');
    end

    app.scatterAll = scatter(app.scoreAx, nan, nan, 16, app.baseScatterColor, 'filled');
    try
        app.scatterAll.MarkerFaceAlpha = 0.90;
    catch
    end

    app.roiScatter = gobjects(1, app.maxRoi);
    for initScatterLoopIdx = 1:app.maxRoi
        app.roiScatter(initScatterLoopIdx) = scatter( ...
            app.scoreAx, nan, nan, 30, app.roiColors(initScatterLoopIdx, :), ...
            'filled', ...
            'MarkerEdgeColor', [1 1 1], ...
            'LineWidth', 0.7);
    end
    hold(app.scoreAx, 'off');

    refreshWorkspaceList();
    updateSpectraPlot();
    updateRoiButtonStyles();
    updateSummaryLabel();

    function refreshWorkspaceList()
        ws = evalin('base', 'whos');
        keep = false(size(ws));
        for wsLoopIdx = 1:numel(ws)
            keep(wsLoopIdx) = isNumeric2D(ws(wsLoopIdx));
        end

        names = {ws(keep).name};
        if isempty(names)
            app.isUpdatingList = true;
            app.varDropDown.Items = {'<no numeric 2D matrices>'};
            app.varDropDown.Value = '<no numeric 2D matrices>';
            app.isUpdatingList = false;

            stopDrawingState(false);
            clearAllRoiData();
            clearFreehandLine();
            app.currentVarName = '';
            app.data = [];
            app.scores = [];

            set(app.scatterAll, 'XData', nan, 'YData', nan);
            updateRoiPatches();
            updateRoiScatter();
            updateSpectraPlot();
            setControlsForNoData();
            updateRoiButtonStyles();
            updateSummaryLabel();
            setStatus('No numeric 2D matrix found in base workspace.');
            return;
        end

        loadedVarStillAvailable = ~isempty(app.data) && ~isempty(app.currentVarName) && ...
            any(strcmp(app.currentVarName, names));

        if loadedVarStillAvailable
            items = names;
            targetValue = app.currentVarName;
        else
            % Keep GUI idle until user explicitly chooses a matrix to load.
            items = [{'select matrix...'}, names];
            targetValue = 'select matrix...';
            if ~isempty(app.data)
                stopDrawingState(false);
                clearAllRoiData();
                clearFreehandLine();
                app.currentVarName = '';
                app.data = [];
                app.scores = [];
                set(app.scatterAll, 'XData', nan, 'YData', nan);
                updateRoiPatches();
                updateRoiScatter();
                updateSpectraPlot();
                updateRoiButtonStyles();
                updateSummaryLabel();
            end
        end

        currentValue = app.varDropDown.Value;
        needUpdate = ~isequal(app.varDropDown.Items, items) || ~strcmp(currentValue, targetValue) || ...
            strcmp(app.varDropDown.Enable, 'off');

        if needUpdate
            app.isUpdatingList = true;
            app.varDropDown.Items = items;
            app.varDropDown.Value = targetValue;
            app.varDropDown.Enable = 'on';
            app.isUpdatingList = false;
        end

        if loadedVarStillAvailable
            setControlsForReady();
            updateRoiButtonStyles();
            updateSummaryLabel();
            setStatus(sprintf('Loaded "%s". Active ROI%d.', app.currentVarName, app.activeRoi));
        else
            setControlsForWorkspaceOnly();
            updateRoiButtonStyles();
            updateSummaryLabel();
            setStatus(sprintf('Found %d matrix variables. Select one to load.', numel(names)));
        end
    end

    function tf = isNumeric2D(w)
        numericClasses = {'double', 'single', 'int8', 'uint8', 'int16', ...
            'uint16', 'int32', 'uint32', 'int64', 'uint64'};
        tf = ismember(w.class, numericClasses) && numel(w.size) == 2 && ...
            all(w.size > 0) && w.size(1) >= 2 && w.size(2) >= 1;
    end

    function loadMatrixFromWorkspace()
        if app.isUpdatingList || strcmp(app.varDropDown.Enable, 'off') || app.isDrawing
            return;
        end

        varName = app.varDropDown.Value;
        if strcmp(varName, 'select matrix...') || strcmp(varName, '<no numeric 2D matrices>')
            setControlsForWorkspaceOnly();
            setStatus('Select a matrix from the dropdown to load it.');
            return;
        end
        try
            x = evalin('base', varName);
        catch
            refreshWorkspaceList();
            return;
        end

        if ~isnumeric(x) || ~ismatrix(x) || isempty(x)
            uialert(app.fig, sprintf('"%s" is not a valid numeric 2D matrix.', varName), 'Load error');
            return;
        end

        x = double(x);
        if size(x, 1) < 2
            uialert(app.fig, 'Matrix must have at least 2 rows.', 'Load error');
            return;
        end

        if any(~isfinite(x(:)))
            uialert(app.fig, 'Matrix contains NaN/Inf. Please clean data first.', 'Load error');
            return;
        end

        stopDrawingState(false);
        clearFreehandLine();
        clearAllRoiData();

        app.data = x;
        app.currentVarName = varName;
        app.scores = computeScores2D(x);
        app.activeRoi = 1;
        app.isRoiArmed = false;

        set(app.scatterAll, 'XData', app.scores(:, 1), 'YData', app.scores(:, 2));
        updateRoiPatches();
        updateRoiScatter();
        updateSpectraPlot();
        updateRoiButtonStyles();
        updateSummaryLabel();
        setControlsForReady();

        if any(strcmp('select matrix...', app.varDropDown.Items))
            app.isUpdatingList = true;
            app.varDropDown.Items = app.varDropDown.Items(2:end);
            if any(strcmp(varName, app.varDropDown.Items))
                app.varDropDown.Value = varName;
            end
            app.isUpdatingList = false;
        end

        title(app.scoreAx, sprintf('Scores 1 vs 2 (%s)', varName), ...
            'Interpreter', 'none', ...
            'Color', app.theme.textPrimary, ...
            'FontWeight', 'bold');
        setStatus(sprintf('Loaded "%s" (%d x %d). Click ROI1/ROI2/ROI3, then draw.', ...
            varName, size(x, 1), size(x, 2)));
    end

    function scores2 = computeScores2D(x)
        xCentered = x - mean(x, 1);
        n = size(xCentered, 1);
        p = size(xCentered, 2);

        if n < 2 || p < 1 || all(var(xCentered, 0, 1) < eps)
            scores2 = zeros(n, 2);
            return;
        end

        usedPCA = false;
        if exist('pca', 'file') == 2
            try
                [~, score] = pca(xCentered, 'NumComponents', min(2, min(n - 1, p)));
                if isempty(score)
                    score = zeros(n, 0);
                end
                scores2 = score;
                usedPCA = true;
            catch
                usedPCA = false;
            end
        end

        if ~usedPCA
            % Conventional SVD scores form: scores = U * S
            [u, s, ~] = svd(xCentered, 'econ');
            nComp = min(2, min(size(u, 2), size(s, 1)));
            if nComp == 0
                scores2 = zeros(n, 0);
            else
                scores2 = u(:, 1:nComp) * s(1:nComp, 1:nComp);
            end
        end

        if size(scores2, 2) < 2
            scores2(:, 2) = 0;
        else
            scores2 = scores2(:, 1:2);
        end
    end

    function armRoi(roiId)
        if isempty(app.data) || isempty(app.scores) || app.isDrawing
            return;
        end

        app.activeRoi = roiId;
        app.isRoiArmed = true;
        clearFreehandLine();
        updateRoiButtonStyles();
        setStatus(sprintf('ROI%d armed. Click and drag on scatter to draw ROI%d.', roiId, roiId));
    end

    function onFigureMouseDown()
        if ~app.isRoiArmed || app.isDrawing || isempty(app.scores)
            return;
        end

        target = hittest(app.fig);
        if isempty(target) || ~isgraphics(target)
            return;
        end

        ax = ancestor(target, 'matlab.graphics.axis.AbstractAxes');
        if isempty(ax) || ax ~= app.scoreAx
            return;
        end

        p0 = currentAxesPointClamped();
        if ~pointInsideAxes(p0)
            return;
        end

        % If ROI is being redrawn, remove previous ROI immediately on click.
        if ~isempty(app.roiIdx{app.activeRoi}) || ~isempty(app.roiPoly{app.activeRoi})
            app.roiIdx{app.activeRoi} = [];
            app.roiPoly{app.activeRoi} = [];
            updateCombinedSelection();
            updateRoiPatches();
            updateRoiScatter();
            updateSpectraPlot();
            updateSummaryLabel();
        end

        app.isDrawing = true;
        app.freehandPoints = p0;
        clearFreehandLine();

        c = app.roiColors(app.activeRoi, :);
        app.freehandLine = line(app.scoreAx, ...
            'XData', p0(1), ...
            'YData', p0(2), ...
            'Color', c, ...
            'LineWidth', 1.6);

        app.fig.WindowButtonMotionFcn = @(~, ~) onFigureMouseMove();
        app.fig.WindowButtonUpFcn = @(~, ~) onFigureMouseUp();

        setControlsDuringDrawing();
        updateRoiButtonStyles();
        setStatus(sprintf('Drawing ROI%d...', app.activeRoi));
    end

    function onFigureMouseMove()
        if ~app.isDrawing
            return;
        end

        p = currentAxesPointClamped();
        if ~isempty(app.freehandPoints)
            dp = p - app.freehandPoints(end, :);
            if hypot(dp(1), dp(2)) < eps
                return;
            end
        end

        app.freehandPoints(end + 1, :) = p;

        if isgraphics(app.freehandLine)
            app.freehandLine.XData = app.freehandPoints(:, 1);
            app.freehandLine.YData = app.freehandPoints(:, 2);
        end
    end

    function onFigureMouseUp()
        if ~app.isDrawing
            return;
        end

        onFigureMouseMove();
        app.isDrawing = false;
        app.fig.WindowButtonMotionFcn = '';
        app.fig.WindowButtonUpFcn = '';

        validDraw = size(app.freehandPoints, 1) >= 3;
        if validDraw
            closedPoly = [app.freehandPoints; app.freehandPoints(1, :)];
            idx = indicesFromPolygon(closedPoly);
            app.roiPoly{app.activeRoi} = closedPoly;
            app.roiIdx{app.activeRoi} = idx(:);
            if isempty(idx)
                finishMsg = sprintf('ROI%d updated: 0 points inside.', app.activeRoi);
            else
                finishMsg = sprintf('ROI%d updated with %d points.', app.activeRoi, numel(idx));
            end
        else
            finishMsg = sprintf('ROI%d drawing too short. ROI left empty.', app.activeRoi);
        end

        app.isRoiArmed = false;
        clearFreehandLine();

        updateCombinedSelection();
        updateRoiPatches();
        updateRoiScatter();
        updateSpectraPlot();
        setControlsForReady();
        updateRoiButtonStyles();
        updateSummaryLabel();
        setStatus(finishMsg);
    end

    function idx = indicesFromPolygon(poly)
        if isempty(poly) || size(poly, 2) ~= 2 || size(poly, 1) < 3
            idx = [];
            return;
        end

        in = inpolygon(app.scores(:, 1), app.scores(:, 2), poly(:, 1), poly(:, 2));
        idx = find(in);
    end

    function p = currentAxesPointClamped()
        cp = app.scoreAx.CurrentPoint;
        p = cp(1, 1:2);
        xl = sort(xlim(app.scoreAx));
        yl = sort(ylim(app.scoreAx));
        p(1) = min(max(p(1), xl(1)), xl(2));
        p(2) = min(max(p(2), yl(1)), yl(2));
    end

    function tf = pointInsideAxes(p)
        xl = sort(xlim(app.scoreAx));
        yl = sort(ylim(app.scoreAx));
        tf = p(1) >= xl(1) && p(1) <= xl(2) && p(2) >= yl(1) && p(2) <= yl(2);
    end

    function updateCombinedSelection()
        allIdx = zeros(0, 1);
        for combineLoopIdx = 1:app.maxRoi
            if ~isempty(app.roiIdx{combineLoopIdx})
                allIdx = [allIdx; app.roiIdx{combineLoopIdx}(:)]; %#ok<AGROW>
            end
        end
        app.selectedIdx = unique(allIdx, 'stable');
    end

    function clearAllRoiData()
        app.roiIdx = cell(1, app.maxRoi);
        app.roiPoly = cell(1, app.maxRoi);
        app.selectedIdx = [];
    end

    function updateRoiPatches()
        for patchLoopIdx = 1:app.maxRoi
            poly = app.roiPoly{patchLoopIdx};
            if ~isempty(poly)
                set(app.roiPatch(patchLoopIdx), ...
                    'XData', poly(:, 1), ...
                    'YData', poly(:, 2), ...
                    'Visible', 'on');
            else
                set(app.roiPatch(patchLoopIdx), ...
                    'XData', nan, ...
                    'YData', nan, ...
                    'Visible', 'off');
            end
        end
    end

    function updateRoiScatter()
        for scatterLoopIdx = 1:app.maxRoi
            if ~isempty(app.roiIdx{scatterLoopIdx}) && ~isempty(app.scores)
                idx = app.roiIdx{scatterLoopIdx};
                set(app.roiScatter(scatterLoopIdx), ...
                    'XData', app.scores(idx, 1), ...
                    'YData', app.scores(idx, 2));
            else
                set(app.roiScatter(scatterLoopIdx), 'XData', nan, 'YData', nan);
            end
        end

        set(app.scatterAll, 'CData', app.baseScatterColor, 'SizeData', 14);
        try
            app.scatterAll.MarkerFaceAlpha = 0.90;
        catch
        end
    end

    function saveActiveRoiDialog()
        if app.isDrawing || isempty(app.data)
            return;
        end

        app.isRoiArmed = false;
        updateRoiButtonStyles();

        roiId = app.activeRoi;
        idx = app.roiIdx{roiId};
        if isempty(idx)
            uialert(app.fig, sprintf('ROI%d is empty. Draw this ROI first.', roiId), 'Save ROI');
            return;
        end

        defaultIdxName = firstAvailableVarName(sprintf('%s_roi%d_idx', app.currentVarName, roiId));
        defaultSpecName = firstAvailableVarName(sprintf('%s_roi%d_spectra', app.currentVarName, roiId));

        dlg = uifigure( ...
            'Name', sprintf('Save ROI%d', roiId), ...
            'Position', [350 250 500 190], ...
            'Resize', 'off', ...
            'WindowStyle', 'modal', ...
            'Color', app.theme.bgPrimary);

        dlgGrid = uigridlayout(dlg, [4, 2]);
        dlgGrid.RowHeight = {24, 34, 34, 44};
        dlgGrid.ColumnWidth = {220, '1x'};
        dlgGrid.Padding = [12 12 12 12];
        dlgGrid.RowSpacing = 8;
        dlgGrid.ColumnSpacing = 10;
        dlgGrid.BackgroundColor = app.theme.bgPrimary;

        infoLabel = uilabel(dlgGrid, ...
            'Text', sprintf('Saving ROI%d (%d selected rows)', roiId, numel(idx)), ...
            'FontWeight', 'bold', ...
            'FontName', app.theme.font, ...
            'FontSize', 13, ...
            'FontColor', app.theme.textPrimary);
        infoLabel.Layout.Row = 1;
        infoLabel.Layout.Column = [1 2];

        idxLabel = uilabel(dlgGrid, ...
            'Text', 'Indices variable name:', ...
            'HorizontalAlignment', 'right', ...
            'FontName', app.theme.font, ...
            'FontColor', app.theme.textSecondary);
        idxLabel.Layout.Row = 2;
        idxLabel.Layout.Column = 1;

        idxField = uieditfield(dlgGrid, 'text', 'Value', defaultIdxName);
        idxField.Layout.Row = 2;
        idxField.Layout.Column = 2;
        idxField.FontName = app.theme.font;
        idxField.BackgroundColor = app.theme.panelWhite;

        specLabel = uilabel(dlgGrid, ...
            'Text', 'Selected spectra variable name:', ...
            'HorizontalAlignment', 'right', ...
            'FontName', app.theme.font, ...
            'FontColor', app.theme.textSecondary);
        specLabel.Layout.Row = 3;
        specLabel.Layout.Column = 1;

        specField = uieditfield(dlgGrid, 'text', 'Value', defaultSpecName);
        specField.Layout.Row = 3;
        specField.Layout.Column = 2;
        specField.FontName = app.theme.font;
        specField.BackgroundColor = app.theme.panelWhite;

        buttonGrid = uigridlayout(dlgGrid, [1, 2]);
        buttonGrid.RowHeight = {'1x'};
        buttonGrid.ColumnWidth = {'1x', '1x'};
        buttonGrid.Padding = [0 0 0 0];
        buttonGrid.ColumnSpacing = 8;
        buttonGrid.Layout.Row = 4;
        buttonGrid.Layout.Column = [1 2];
        buttonGrid.BackgroundColor = app.theme.bgPrimary;

        cancelBtn = uibutton(buttonGrid, ...
            'Text', 'Cancel', ...
            'ButtonPushedFcn', @(~, ~) delete(dlg));
        cancelBtn.Layout.Column = 1;
        cancelBtn.FontName = app.theme.font;
        cancelBtn.FontWeight = 'bold';
        cancelBtn.BackgroundColor = app.theme.btnNeutral;
        cancelBtn.FontColor = app.theme.btnNeutralText;

        saveBtn = uibutton(buttonGrid, ...
            'Text', 'Save', ...
            'ButtonPushedFcn', @(~, ~) doSave());
        saveBtn.Layout.Column = 2;
        saveBtn.FontName = app.theme.font;
        saveBtn.FontWeight = 'bold';
        saveBtn.BackgroundColor = app.theme.accent;
        saveBtn.FontColor = [1 1 1];

        function doSave()
            idxVar = strtrim(idxField.Value);
            specVar = strtrim(specField.Value);

            if ~isvarname(idxVar)
                uialert(dlg, 'Indices variable name is not a valid MATLAB variable name.', 'Invalid name');
                return;
            end
            if ~isvarname(specVar)
                uialert(dlg, 'Spectra variable name is not a valid MATLAB variable name.', 'Invalid name');
                return;
            end
            if strcmp(idxVar, specVar)
                uialert(dlg, 'Use different names for indices and spectra variables.', 'Invalid names');
                return;
            end

            idxOut = idx(:);
            spectraOut = app.data(idxOut, :);

            assignin('base', idxVar, idxOut);
            assignin('base', specVar, spectraOut);

            if isvalid(dlg)
                delete(dlg);
            end

            setStatus(sprintf('Saved ROI%d as "%s" and "%s".', roiId, idxVar, specVar));
            refreshWorkspaceList();
        end
    end

    function clearActiveRoi()
        if app.isDrawing || isempty(app.data)
            return;
        end

        app.isRoiArmed = false;
        roiId = app.activeRoi;
        if isempty(app.roiIdx{roiId}) && isempty(app.roiPoly{roiId})
            setStatus(sprintf('ROI%d is already empty.', roiId));
            updateRoiButtonStyles();
            return;
        end

        app.roiIdx{roiId} = [];
        app.roiPoly{roiId} = [];
        clearFreehandLine();

        updateCombinedSelection();
        updateRoiPatches();
        updateRoiScatter();
        updateSpectraPlot();
        updateRoiButtonStyles();
        updateSummaryLabel();
        setStatus(sprintf('ROI%d cleared.', roiId));
    end

    function nameOut = firstAvailableVarName(baseName)
        base = matlab.lang.makeValidName(baseName);
        if isempty(base)
            base = 'selection';
        end

        nameOut = base;
        suffixCounter = 1;
        while evalin('base', sprintf('exist(''%s'', ''var'')', nameOut))
            nameOut = sprintf('%s_%d', base, suffixCounter);
            suffixCounter = suffixCounter + 1;
        end
    end

    function updateSpectraPlot()
        for roiPlotIdx = 1:app.maxRoi
            ax = app.specAxes(roiPlotIdx);
            ax.Visible = 'on';
            ax.Layout.Row = roiPlotIdx;
            ax.Layout.Column = 1;
            ax.YLimMode = 'auto';
            if isempty(app.data)
                ax.XLimMode = 'auto';
            else
                nVar = size(app.data, 2);
                if nVar <= 1
                    ax.XLim = [0.5 1.5];
                else
                    ax.XLim = [1 nVar];
                end
            end
            ax.Color = app.theme.panelWhite;
            ax.XColor = app.theme.textSecondary;
            ax.YColor = app.theme.textSecondary;
            ax.FontName = app.theme.font;
            ax.FontSize = 11;
            applyGridStyle(ax);

            if roiPlotIdx == app.maxRoi
                xlabel(ax, 'Variable index', ...
                    'Color', app.theme.textSecondary, ...
                    'FontName', app.theme.font);
            else
                xlabel(ax, '', ...
                    'Color', app.theme.textSecondary, ...
                    'FontName', app.theme.font);
                ax.XTickLabel = [];
            end
            ylabel(ax, 'Intensity (A.U.)', ...
                'Color', app.theme.textSecondary, ...
                'FontName', app.theme.font);

            if isempty(app.data)
                title(ax, sprintf('ROI%d', roiPlotIdx), ...
                    'Color', app.roiColors(roiPlotIdx, :), ...
                    'FontWeight', 'bold');
                set(app.specRawLine(roiPlotIdx), 'XData', nan, 'YData', nan, 'Visible', 'off');
                set(app.specMeanLine(roiPlotIdx), 'XData', nan, 'YData', nan, 'Visible', 'off');
                set(app.specText(roiPlotIdx), 'String', 'No data loaded', 'Visible', 'on');
                continue;
            end

            idx = app.roiIdx{roiPlotIdx};
            if isempty(idx)
                title(ax, sprintf('ROI%d (0 rows)', roiPlotIdx), ...
                    'Color', app.roiColors(roiPlotIdx, :), ...
                    'FontWeight', 'bold');
                set(app.specRawLine(roiPlotIdx), 'XData', nan, 'YData', nan, 'Visible', 'off');
                set(app.specMeanLine(roiPlotIdx), 'XData', nan, 'YData', nan, 'Visible', 'off');
                set(app.specText(roiPlotIdx), 'String', 'No selection', 'Visible', 'on');
                continue;
            end

            spectra = app.data(idx, :);
            xAxis = 1:size(spectra, 2);
            thinColor = blendColor(app.roiColors(roiPlotIdx, :), [1 1 1], 0.58);
            [xRaw, yRaw] = packSpectraForSingleLine(spectra);
            meanSpec = mean(spectra, 1);

            set(app.specRawLine(roiPlotIdx), ...
                'XData', xRaw, ...
                'YData', yRaw, ...
                'Color', thinColor, ...
                'Visible', 'on');
            set(app.specMeanLine(roiPlotIdx), ...
                'XData', xAxis, ...
                'YData', meanSpec, ...
                'Color', app.roiColors(roiPlotIdx, :), ...
                'Visible', 'on');
            set(app.specText(roiPlotIdx), 'String', '', 'Visible', 'off');

            title(ax, sprintf('ROI%d (%d rows)', roiPlotIdx, numel(idx)), ...
                'Color', app.roiColors(roiPlotIdx, :), ...
                'FontWeight', 'bold');
        end
    end

    function clearSpecAxes()
        if isempty(app.specAxes) || ~all(isgraphics(app.specAxes))
            return;
        end

        for clearLoopIdx = 1:app.maxRoi
            ax = app.specAxes(clearLoopIdx);
            ax.Visible = 'off';
            set(app.specRawLine(clearLoopIdx), 'XData', nan, 'YData', nan, 'Visible', 'off');
            set(app.specMeanLine(clearLoopIdx), 'XData', nan, 'YData', nan, 'Visible', 'off');
            set(app.specText(clearLoopIdx), 'String', '', 'Visible', 'off');
        end
    end

    function updateRoiButtonStyles()
        for styleLoopIdx = 1:app.maxRoi
            nPts = numel(app.roiIdx{styleLoopIdx});
            labelColor = blendColor(app.theme.btnNeutralText, app.roiColors(styleLoopIdx, :), 0.55);
            if nPts > 0
                baseColor = blendColor(app.theme.btnNeutral, app.roiColors(styleLoopIdx, :), 0.36);
            else
                baseColor = blendColor(app.theme.btnNeutral, app.roiColors(styleLoopIdx, :), 0.16);
            end

            app.roiButtons(styleLoopIdx).Text = sprintf('ROI%d (%d)', styleLoopIdx, nPts);
            app.roiButtons(styleLoopIdx).FontColor = labelColor;
            app.roiButtons(styleLoopIdx).FontWeight = 'normal';
            app.roiButtons(styleLoopIdx).BackgroundColor = baseColor;
        end

        if app.activeRoi >= 1 && app.activeRoi <= app.maxRoi
            app.roiButtons(app.activeRoi).FontWeight = 'bold';
            if app.isRoiArmed
                app.roiButtons(app.activeRoi).BackgroundColor = blendColor(app.theme.btnNeutral, app.roiColors(app.activeRoi, :), 0.62);
            else
                app.roiButtons(app.activeRoi).BackgroundColor = blendColor(app.theme.btnNeutral, app.roiColors(app.activeRoi, :), 0.50);
            end
        end
    end

    function updateSummaryLabel()
        counts = zeros(1, app.maxRoi);
        for summaryLoopIdx = 1:app.maxRoi
            counts(summaryLoopIdx) = numel(app.roiIdx{summaryLoopIdx});
        end
        totalAcrossRoi = sum(counts);
        totalUnique = numel(app.selectedIdx);
        app.summaryLabel.Text = sprintf( ...
            '   ROI1: %d pts | ROI2: %d pts | ROI3: %d pts | Sum across ROIs: %d pts | Unique total: %d pts', ...
            counts(1), counts(2), counts(3), totalAcrossRoi, totalUnique);
    end

    function c = blendColor(c1, c2, alpha)
        c = (1 - alpha) * c1 + alpha * c2;
    end

    function applyGridStyle(ax)
        ax.GridColor = app.theme.gridMajor;
        if isprop(ax, 'MinorGridColor')
            ax.MinorGridColor = app.theme.gridMinor;
        end
        ax.GridAlpha = 0.38;
        ax.MinorGridAlpha = 0.24;
        ax.XGrid = 'on';
        ax.YGrid = 'on';
        ax.XMinorGrid = 'on';
        ax.YMinorGrid = 'on';
        ax.Layer = 'top';
        grid(ax, 'on');
        grid(ax, 'minor');
    end

    function [xLine, yLine] = packSpectraForSingleLine(spectra)
        if isempty(spectra)
            xLine = nan;
            yLine = nan;
            return;
        end

        [nRows, nCols] = size(spectra);
        xMat = [repmat(1:nCols, nRows, 1), nan(nRows, 1)];
        yMat = [spectra, nan(nRows, 1)];
        xLine = reshape(xMat.', 1, []);
        yLine = reshape(yMat.', 1, []);
    end

    function setControlsForNoData()
        app.varDropDown.Enable = 'off';
        app.roiButtons(1).Enable = 'off';
        app.roiButtons(2).Enable = 'off';
        app.roiButtons(3).Enable = 'off';
        app.saveButton.Enable = 'off';
        app.clearButton.Enable = 'off';
    end

    function setControlsForWorkspaceOnly()
        app.varDropDown.Enable = 'on';
        app.roiButtons(1).Enable = 'off';
        app.roiButtons(2).Enable = 'off';
        app.roiButtons(3).Enable = 'off';
        app.saveButton.Enable = 'off';
        app.clearButton.Enable = 'off';
    end

    function setControlsForReady()
        if isempty(app.data)
            setControlsForWorkspaceOnly();
            return;
        end
        app.varDropDown.Enable = 'on';
        app.roiButtons(1).Enable = 'on';
        app.roiButtons(2).Enable = 'on';
        app.roiButtons(3).Enable = 'on';
        app.saveButton.Enable = 'on';
        app.clearButton.Enable = 'on';
    end

    function setControlsDuringDrawing()
        app.varDropDown.Enable = 'off';
        app.roiButtons(1).Enable = 'off';
        app.roiButtons(2).Enable = 'off';
        app.roiButtons(3).Enable = 'off';
        app.saveButton.Enable = 'off';
        app.clearButton.Enable = 'off';
    end

    function stopDrawingState(enableControls)
        if nargin < 1
            enableControls = true;
        end

        app.isRoiArmed = false;
        app.isDrawing = false;
        app.fig.WindowButtonMotionFcn = '';
        app.fig.WindowButtonUpFcn = '';

        if enableControls && isvalid(app.fig)
            setControlsForReady();
        end
    end

    function clearFreehandLine()
        if isgraphics(app.freehandLine)
            delete(app.freehandLine);
        end
        app.freehandLine = gobjects(1);
        app.freehandPoints = zeros(0, 2);
    end

    function setStatus(msg)
        app.statusLabel.Text = msg;
        drawnow limitrate;
    end

    function onCloseFigure()
        stopDrawingState(false);
        clearFreehandLine();
        clearSpecAxes();
        delete(app.fig);
    end
end





