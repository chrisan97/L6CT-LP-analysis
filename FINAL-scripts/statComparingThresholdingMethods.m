clear all
close all
clc

load('varyingThresholdStruct.mat', 'varyingThresholdStruct');

filePath= "E:\ABBA\!FINAL_ABBA-ALIGNMENT\Analysis_Scripts\Output_Plots"
% Define directories for saving plots
pValueDir = filePath + '/pValueBarPlots';
rawIntDenDir = filePath +'/rawIntDenComparisons';

% Create folders if they don't exist
if ~exist(pValueDir, 'dir')
    mkdir(pValueDir);
end
if ~exist(rawIntDenDir, 'dir')
    mkdir(rawIntDenDir);
end

animalNames = fieldnames(varyingThresholdStruct);

% Initialize result storage
summary = struct();  % summary.(color).(method) = vector of p-values

for a = 1:length(animalNames)
    animal = animalNames{a};

    if ~isstruct(varyingThresholdStruct.(animal))
        fprintf('Skipping %s (not a struct)\n', animal);
        continue;
    end

    colorNames = fieldnames(varyingThresholdStruct.(animal));

    for c = 1:length(colorNames)
        color = colorNames{c};
        thresholdTypes = fieldnames(varyingThresholdStruct.(animal).(color));

        if ~ismember('original', thresholdTypes)
            warning('No "original" for %s - %s. Skipping.', animal, color);
            continue;
        end

        originalData = varyingThresholdStruct.(animal).(color).original.rawIntDen;

        comparisons = {};
        pValues = [];

        for t = 1:length(thresholdTypes)
            thisType = thresholdTypes{t};
            if strcmp(thisType, 'original')
                continue;
            end

            thisData = varyingThresholdStruct.(animal).(color).(thisType).rawIntDen;

            minLen = min(length(originalData), length(thisData));
            if minLen == 0
                warning('Empty data for %s - %s - %s. Skipping.', animal, color, thisType);
                continue;
            end

            [~, p] = ttest(originalData(1:minLen), thisData(1:minLen));

            % Store in summary structure
            if ~isfield(summary, color)
                summary.(color) = struct();
            end
            if ~isfield(summary.(color), thisType)
                summary.(color).(thisType) = [];
            end
            summary.(color).(thisType)(end+1) = p;

            comparisons{end+1} = thisType;
            pValues(end+1) = p;
        end
        
        % Plot individual bar plot using raw p-values
        figure;
        bar(pValues);
        set(gca, 'XTickLabel', comparisons, 'XTick', 1:length(comparisons));
        ylabel('p-value');
        title(sprintf('Paired t-tests: %s - %s vs Original', animal, color));
        yline(0.05, '--r', 'p = 0.05');

        % Save figure
        filename = sprintf('%s/%s_%s_pValues.png', pValueDir, animal, color);
        saveas(gcf, filename);
        close(gcf);  % close the figure to avoid clutter

    end
end

%%rawintden pixel count comparison between methods using paired t test bar
%%plots

for a = 1:length(animalNames)
    animal = animalNames{a};

    if ~isstruct(varyingThresholdStruct.(animal))
        fprintf('Skipping %s (not a struct)\n', animal);
        continue;
    end

    colorNames = fieldnames(varyingThresholdStruct.(animal));

    for c = 1:length(colorNames)
        color = colorNames{c};
        thresholdTypes = fieldnames(varyingThresholdStruct.(animal).(color));

        if ~ismember('original', thresholdTypes)
            warning('No "original" for %s - %s. Skipping.', animal, color);
            continue;
        end

        originalData = varyingThresholdStruct.(animal).(color).original.rawIntDen;

        % Initialize plotting data
        allMeans = [];
        allData = {};
        pValues = [];
        labels = {};

        for t = 1:length(thresholdTypes)
            thisType = thresholdTypes{t};
            if strcmp(thisType, 'original')
                continue;
            end

            if ~isfield(varyingThresholdStruct.(animal).(color), thisType)
                continue;
            end

            thisData = varyingThresholdStruct.(animal).(color).(thisType).rawIntDen;

            minLen = min(length(originalData), length(thisData));
            if minLen == 0
                continue;
            end

            orig = originalData(1:minLen);
            thres = thisData(1:minLen);

            allData{end+1} = struct('original', orig, 'threshold', thres);
            allMeans(end+1,:) = [mean(orig), mean(thres)];
            labels{end+1} = thisType;

            [~, p] = ttest(orig, thres);
            pValues(end+1) = p;
        end

        % Plot
        figure;
        hold on;

        % Bar plot of means: grouped [original, threshold]
        numBars = length(labels);
        barData = reshape(allMeans', 2, [])';
        barHandles = bar(barData);
        barHandles(1).FaceColor = [0.3 0.6 0.9];  % original
        barHandles(2).FaceColor = [0.9 0.4 0.4];  % threshold

        % Offset for scatter
        xOriginal = (1:numBars) - 0.15;
        xThresh   = (1:numBars) + 0.15;

        for i = 1:numBars
            orig = allData{i}.original;
            thres = allData{i}.threshold;

            % Scatter individual points
            scatter(repmat(xOriginal(i), size(orig)), orig, 20, 'b', 'filled', 'jitter', 'on', 'jitterAmount', 0.05);
            scatter(repmat(xThresh(i), size(thres)), thres, 20, 'r', 'filled', 'jitter', 'on', 'jitterAmount', 0.05);

            % Connect paired points
            for j = 1:length(orig)
                plot([xOriginal(i), xThresh(i)], [orig(j), thres(j)], 'k-', 'LineWidth', 0.5, 'Color', [0.5 0.5 0.5 0.3]);
            end

            % Annotate significance
            yMax = max([orig(:); thres(:)]) * 1.05;
            if pValues(i) < 0.05
                text(mean([xOriginal(i), xThresh(i)]), yMax, '*', 'FontSize', 14, 'HorizontalAlignment', 'center');
            end
        end

        % Finalize and save figure
        set(gca, 'XTick', 1:numBars, 'XTickLabel', labels);
        ylabel('Raw Integrated Density');
        title(sprintf('%s - %s: Original vs Alternative Thresholds (Paired)', animal, color));
        legend({'Original', 'Alternative ThresholdType'}, 'Location', 'Best');
        xtickangle(45);
        hold off;

        % Save figure
        filename = sprintf('%s/%s_%s_rawIntDen.png', rawIntDenDir, animal, color);
        saveas(gcf, filename);
        close(gcf);  % close the figure to avoid clutter
    end
end



%% Summary box plot (raw p-values)
colors = fieldnames(summary);

for c = 1:length(colors)
    color = colors{c};
    methods = fieldnames(summary.(color));

    avgP = zeros(size(methods));
    stdP = zeros(size(methods));

    for m = 1:length(methods)
        pVec = summary.(color).(methods{m});
        avgP(m) = mean(pVec);
        stdP(m) = std(pVec);  % You can also use std(pVec)/sqrt(n) for SEM
    end

    % Plot with error bars
    figure;
    bar(avgP); hold on;
    errorbar(1:length(methods), avgP, stdP, '.k', 'LineWidth', 1.5);

    set(gca, 'XTickLabel', methods, 'XTick', 1:length(methods));
    ylabel('Mean p-value ± STD');
    title(['Summary of Significance: ', color, ' Channel']);
    yline(0.05, '--r', 'p = 0.05');
end

%% Heatmap of raw p-values across animals and thresholding methods

for c = 1:length(colors)
    color = colors{c};
    methods = fieldnames(summary.(color));

    % Collect a list of all animals that contributed data
    animalMap = containers.Map();  % key: animal name, value: index
    animalCounter = 1;

    % First pass to map animals
    for a = 1:length(animalNames)
        animal = animalNames{a};
        if isfield(varyingThresholdStruct, animal) && isfield(varyingThresholdStruct.(animal), color)
            thresholdTypes = fieldnames(varyingThresholdStruct.(animal).(color));
            if ismember('original', thresholdTypes)
                animalMap(animal) = animalCounter;
                animalCounter = animalCounter + 1;
            end
        end
    end

    % Initialize heatmap matrix
    numMethods = length(methods);
    numAnimals = animalMap.Count;
    heatMatrix = NaN(numMethods, numAnimals);
    animalList = keys(animalMap);

    % Fill matrix
    for m = 1:numMethods
        method = methods{m};
        pVec = summary.(color).(method);

        % Loop through p-values and assign based on matching animal
        count = 0;
        for a = 1:length(animalNames)
            animal = animalNames{a};
            if isfield(varyingThresholdStruct, animal) && ...
               isfield(varyingThresholdStruct.(animal), color) && ...
               isfield(varyingThresholdStruct.(animal).(color), method)

                count = count + 1;
                if animalMap.isKey(animal)
                    idx = animalMap(animal);
                    heatMatrix(m, idx) = pVec(count);
                end
            end
        end
    end

    % Plot heatmap using raw p-values
    figure;
    imagesc(heatMatrix);
    colormap('hot'); colorbar;
    title(['Heatmap of p-values: ', color, ' Channel']);
    xlabel('Animal');
    ylabel('Thresholding Method');
    set(gca, 'YTick', 1:numMethods, 'YTickLabel', methods);
    set(gca, 'XTick', 1:numAnimals, 'XTickLabel', animalList, 'XTickLabelRotation', 45);
    caxis([0 1]);
end
