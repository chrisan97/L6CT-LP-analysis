%% Written by Sam Bronckers originally
% edited by Chris (Seong Yeol) An 10/29/25 
% san11@jh.edu
%
% This code reads .txt files from each brain region
% (animalName-AdjustedContrastLog) and processes them to make control plots
% This plot compares adjusted contrast values across different sections as
% well as animals.

clear all
clc

%% First, copy over AdjustedContrastLogs.txt files
% --- User inputs ---
region = input('Enter region (e.g., LP, LGN, LD): ', 's');

% --- Define source and destination paths ---
basePath = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED';
srcPath = fullfile(basePath, animalName, 'thalamus_border_analysis', region, 'Cropped');
dstPath = fullfile(basePath, 'Threshold_Logs', [region '_Threshold_Logs'], 'AdjustedContrastLogs');

% --- Make sure destination exists ---
if ~exist(dstPath, 'dir')
    mkdir(dstPath);
end

% --- Find all animal folders ending with _10x ---
allDirs = dir(basePath);
isAnimalDir = [allDirs.isdir] & endsWith({allDirs.name}, '_10x');
animalDirs = allDirs(isAnimalDir);

% --- Loop through each animal folder ---
for i = 1:numel(animalDirs)
    animalName = animalDirs(i).name;
    srcPath = fullfile(basePath, animalName, 'thalamus_border_analysis', region, 'Cropped');

    if ~exist(srcPath, 'dir')
        fprintf('Skipping %s (no %s folder found)\n', animalName, region);
        continue;
    end

    % Find AdjustedContrastLog file
    pattern = sprintf('-AdjustedContrastLog.txt');
    txtFiles = dir(fullfile(srcPath, '*.txt'));
    matchIdx = arrayfun(@(f) contains(f.name, pattern, 'IgnoreCase', true), txtFiles);
    selectedFiles = txtFiles(matchIdx);

    % Copy if found
    if isempty(selectedFiles)
        fprintf('No matching file for %s in %s\n', animalName, region);
    else
        for k = 1:numel(selectedFiles)
            srcFile = fullfile(selectedFiles(k).folder, selectedFiles(k).name);
            dstFile = fullfile(dstPath, selectedFiles(k).name);
            copyfile(srcFile, dstFile);
            fprintf('Copied: %s → %s\n', selectedFiles(k).name, dstPath);
        end
    end
end

fprintf('Done copying AdjustedContrastLog files for region %s.\n', region);

%% Read in AdjustContrastLog.txt files

% Locate ROI analysis file for current region
roiDir = fullfile(basePath, 'Threshold_Logs', [region '_Threshold_Logs']);
roiFile = dir(fullfile(roiDir, 'roi_analysis_*.mat'));
if isempty(roiFile)
    error('No roi_analysis_*.mat file found in %s', roiDir);
end

load(fullfile(roiDir, roiFile(1).name), 'roi_data');
fprintf('Loaded ROI data from %s\n', roiFile(1).name);

analyzedPath = dstPath;
txtFiles = dir(fullfile(analyzedPath, '*.txt'));

% initialize structures to save
backgroundThreshold = struct();
otsuThreshold = struct();

for i = 1:numel(txtFiles) % iterate text files
    fileName = txtFiles(i).name;
    filePath = fullfile(txtFiles(i).folder, fileName);

    % Extract animal name
    tokens = regexp(fileName, '^(.*?)\-AdjustedContrastLog', 'tokens');
    if isempty(tokens)
        fprintf('Skipping unrecognized filename format: %s\n', fileName);
        continue;
    end
    animalName = tokens{1}{1};

    % Match ROI entry by nt_folder
    matchIdx = find(arrayfun(@(x) contains(x.nt_folder, animalName, 'IgnoreCase', true), roi_data));

    if isempty(matchIdx)
        fprintf('No ROI data match for %s — skipping ROI mask.\n', animalName);
        slice_min = NaN; 
        slice_max = NaN;
    else
        % If multiple matches, take first
        slice_min = roi_data(matchIdx(1)).slice_min; % these are the slice entries that has the ROI
        slice_max = roi_data(matchIdx(1)).slice_max; % these are the slice entries that has the ROI
    end

    % intialize matrices to save 
    bg = struct('Red', [], 'Green', [], 'Blue', []);
    otsu = struct('Red', [], 'Green', [], 'Blue', []);

    % read text file
    fid = fopen(filePath, 'r');
    if fid == -1
        warning('Could not open %s', filePath);
        continue;
    end

    while ~feof(fid) % iterate through the lines
        line = strtrim(fgetl(fid));
        if isempty(line) % skip is the line is empty
            continue;
        end

        colorMatch = regexp(line, '^(Red|Green|Blue)', 'tokens', 'once'); % find the color
        if isempty(colorMatch)
            continue;
        end
        color = colorMatch{1};

        % Slice number. Slice number always comes in a form: 'Red slice4'
        sliceTokens = regexp(line, [color ' slice(\d+)'], 'tokens', 'once');
        if isempty(sliceTokens)
            continue;
        end
        sliceNum = str2double(sliceTokens{1});

        % Determine if within ROI slices
        if ~isnan(slice_min) && ~isnan(slice_max) % if the slice entries exist
            inROI = sliceNum >= slice_min && sliceNum <= slice_max; % only in ROI slices if it's between min and max
        else
            inROI = 0; % otherwise set to zero
        end

        % Parse and assign
        if contains(line, 'Contrast adjusted', 'IgnoreCase', true) % if it's the background threshold
            numMatch = regexp(line, 'Min\s*=\s*(\d+)', 'tokens', 'once'); % find whatever that comes after min
            if ~isempty(numMatch)
                value = str2double(numMatch{1});
                bg.(color)(:, end+1) = [value; inROI];
            end

        elseif contains(line, 'Otsu Threshold adjusted', 'IgnoreCase', true) % if it's the otsu threshold
            numMatch = regexp(line, 'Min\s*=\s*(\d+)', 'tokens', 'once'); % find whatever that comes after min
            if ~isempty(numMatch)
                value = str2double(numMatch{1});
                otsu.(color)(:, end+1) = [value; inROI];
            end
        end
    end
    fclose(fid);

    backgroundThreshold.(animalName) = bg;
    otsuThreshold.(animalName) = otsu;
end

fprintf('\nFinished analyzing %d AdjustedContrastLog files (ROI-aware).\n', numel(txtFiles));
save(fullfile(analyzedPath, sprintf('contrastThreshold_%s.mat', upper(region))), ...
     'backgroundThreshold', 'otsuThreshold', '-v7.3');

%% Plot threshold distributions by animal and color
colors = {'Red', 'Green', 'Blue'};
thresholdTypes = {'backgroundThreshold', 'otsuThreshold'};
thresholdData = {backgroundThreshold, otsuThreshold};

for t = 1:numel(thresholdTypes)
    dataType = thresholdTypes{t};
    dataStruct = thresholdData{t};
        
    for c = 1:numel(colors)
        thresholdFig = figure('Renderer', 'painters', 'Position', [10 10 1900 1080]);
        thisColor = colors{c};
        hold on;

        animals = fieldnames(dataStruct);
        for i = 1:numel(animals)
            animalName = animals{i};
            if ~isfield(dataStruct.(animalName), thisColor)
                continue;
            end

            vals = dataStruct.(animalName).(thisColor);
            if isempty(vals)
                continue;
            end

            yvals = vals(1, :); % row 1
            roiMask = vals(2, :); % row 2

            % X positions for scatter
            xvals = i * ones(size(yvals));

            % Scatter outside ROI (gray, transparent)
            swarmchart(xvals(roiMask == 0), yvals(roiMask == 0), 40, ...
                'MarkerFaceColor', [0.5 0.5 0.5], ...
                'MarkerEdgeColor', 'none', ...
                'MarkerFaceAlpha', 0.4, 'XJitterWidth', 0.3);

            % Scatter inside ROI (red)
            swarmchart(xvals(roiMask == 1), yvals(roiMask == 1), 40, ...
                'MarkerFaceColor', 'r', ...
                'MarkerEdgeColor', 'none', 'XJitterWidth', 0.3);

        end

        hold off;
        xlim([0 numel(animals) + 1]);
        xticks(1:numel(animals));
        xticklabels(animals);
        xtickangle(45);
        ylabel('Threshold Value');
        title(sprintf('%s - %s', dataType, thisColor));
        box off;
        fontsize(14,'points')
        % define figure name
        figureN = sprintf('%s_%s_%s', dataType, upper(region), thisColor);
        saveFigurePdf(thresholdFig, fullfile(roiDir, 'threshold_figures', figureN)) % save figures
    end
end



% % Folder selection with custom title and starting directory
% start_path = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED\Threshold_Logs';  % Starting directory (use pwd for current directory)
% dialog_title = 'Select a folder for data processing';
% txtDirec = uigetdir(start_path, dialog_title);
% 
% if txtDirec == 0
%     error('No folder selected. Operation cancelled.');
% else
%     fprintf('You selected: %s\n', txtDirec);
% end
% 
% txtList = dir(fullfile(txtDirec,'*.txt'));
% 
% sliceRange = readtable(fullfile(txtDirec,'RangeOfRelevantSections.xlsx'));
% 
% contrastMinMaxVals = struct();
% 
% for i = 1:length(txtList)
%     fileName = txtList(i).name;
%     filePath = fullfile(txtDirec, fileName);
% 
%     % Also parse fileName
%     tempName = erase(fileName,'Cropped-FINAL_');
%     animalName = extractBefore(tempName,'-');
% 
%     % Read the text file as a table
%     dataTable = readtable(filePath, 'Delimiter', '\t' , 'ReadVariableNames', false); % Adjust delimiter as needed
% 
%     % Now I want to go through the table and extract only the variables I
%     % want.
%     thisAnimalSliceRange = sliceRange(strcmp(sliceRange.AnimalName, animalName), :);
% 
%     redContrast = {};
%     greenContrast = {};
%     blueContrast = {};
%     for j = 1:height(dataTable)
%         if contains(dataTable{j,:}{1,1},'Red')
%             redContrast{end+1} = dataTable{j,:}{1,1};
%         elseif contains(dataTable{j,:}{1,1},'Green')
%             greenContrast{end+1} = dataTable{j,:}{1,1};
%         elseif contains(dataTable{j,:}{1,1},'Blue')
%             blueContrast{end+1} = dataTable{j,:}{1,1};
%         else
%             % do nothing
%         end
%     end
%     redContrast = redContrast'; greenContrast = greenContrast'; blueContrast = blueContrast';
% 
%     % sanity check, size of red green blue cells should be the same
%     assert(length(redContrast) == length(greenContrast)) 
%     assert(length(greenContrast) == length(blueContrast)) 
%     assert(length(redContrast) == length(blueContrast)) 
% 
%     % Now I need to extract individual relevant slice range and then the
%     % min and max range values  
% 
%     %%%%%%%%%%% Red
%     sliceNum_red = cellfun(@str2double,regexp(redContrast, '(?<=slice)\d+', 'match')); % extracts slice number
%     minVal_red = cellfun(@str2double,regexp(redContrast, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
%     maxVal_red = cellfun(@str2double,regexp(redContrast, '(?<=Max\s*=\s*)\d+', 'match')); % extracts max valu
% 
%     startIdx = find(sliceNum_red == thisAnimalSliceRange.Start);
%     endIdx = find(sliceNum_red == thisAnimalSliceRange.Finish);
% 
%     minContrastValToSave_red = minVal_red(startIdx:endIdx);
%     maxContrastValToSave_red = maxVal_red(startIdx:endIdx);
% 
%     %%%%%%%%%%% Green
%     sliceNum_green = cellfun(@str2double,regexp(greenContrast, '(?<=slice)\d+', 'match')); % extracts slice number
%     minVal_green = cellfun(@str2double,regexp(greenContrast, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
%     maxVal_green = cellfun(@str2double,regexp(greenContrast, '(?<=Max\s*=\s*)\d+', 'match')); % extracts max valu
% 
%     startIdx = find(sliceNum_green == thisAnimalSliceRange.Start);
%     endIdx = find(sliceNum_green == thisAnimalSliceRange.Finish);
% 
%     minContrastValToSave_green = minVal_green(startIdx:endIdx);
%     maxContrastValToSave_green = maxVal_green(startIdx:endIdx);
% 
%     %%%%%%%%%%% Blue
%     sliceNum_blue = cellfun(@str2double,regexp(blueContrast, '(?<=slice)\d+', 'match')); % extracts slice number
%     minVal_blue = cellfun(@str2double,regexp(blueContrast, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
%     maxVal_blue = cellfun(@str2double,regexp(blueContrast, '(?<=Max\s*=\s*)\d+', 'match')); % extracts max valu
% 
%     startIdx = find(sliceNum_blue == thisAnimalSliceRange.Start);
%     endIdx = find(sliceNum_blue == thisAnimalSliceRange.Finish);
% 
%     minContrastValToSave_blue = minVal_blue(startIdx:endIdx);
%     maxContrastValToSave_blue = maxVal_blue(startIdx:endIdx);
% 
%     % Save everything into a structure
%     contrastMinMaxVals.(animalName).red = [minContrastValToSave_red maxContrastValToSave_red];
%     contrastMinMaxVals.(animalName).green = [minContrastValToSave_green maxContrastValToSave_green];
%     contrastMinMaxVals.(animalName).blue = [minContrastValToSave_blue maxContrastValToSave_blue];
% end
% 
% %%Process basic stats about Minimum values:
% 
% % Preallocate containers
% animalNames = fieldnames(contrastMinMaxVals);
% nAnimals = numel(animalNames);
% 
% % Initialize arrays
% statsRed = [];
% statsGreen = [];
% statsBlue = [];
% 
% for i = 1:nAnimals
%     name = animalNames{i};
% 
%     redVals = contrastMinMaxVals.(name).red(:,1);
%     greenVals = contrastMinMaxVals.(name).green(:,1);
%     blueVals = contrastMinMaxVals.(name).blue(:,1);
% 
%     % %%remove any entries in the structures with values below 10
%     % redVals   = redVals(redVals   > 10);
%     % greenVals = greenVals(greenVals > 10);
%     % blueVals  = blueVals(blueVals  > 10);
% 
%     % Compute stats for each channel
%     statsRed = [statsRed; ...
%         mean(redVals), mode(redVals), median(redVals), ...
%         prctile(redVals, 0), prctile(redVals, 25), prctile(redVals, 50), prctile(redVals, 75), prctile(redVals, 100)];
% 
%     statsGreen = [statsGreen; ...
%         mean(greenVals), mode(greenVals), median(greenVals), ...
%         prctile(greenVals, 0), prctile(greenVals, 25), prctile(greenVals, 50), prctile(greenVals, 75), prctile(greenVals, 100)];
% 
%     statsBlue = [statsBlue; ...
%         mean(blueVals), mode(blueVals), median(blueVals), ...
%         prctile(blueVals, 0), prctile(blueVals, 25), prctile(blueVals, 50), prctile(blueVals, 75), prctile(blueVals, 100)];
% end
% 
% % Create tables
% statNames = {'Mean', 'Mode', 'Median', 'Min', 'Q1', 'Q2', 'Q3', 'Max'};
% 
% redStatsTable = array2table(statsRed, 'VariableNames', statNames, 'RowNames', animalNames);
% greenStatsTable = array2table(statsGreen, 'VariableNames', statNames, 'RowNames', animalNames);
% blueStatsTable = array2table(statsBlue, 'VariableNames', statNames, 'RowNames', animalNames);
% 
% % Display tables
% disp('RED Channel Statistics:');
% disp(redStatsTable);
% 
% disp('GREEN Channel Statistics:');
% disp(greenStatsTable);
% 
% disp('BLUE Channel Statistics:');
% disp(blueStatsTable);
% 
% 
% 
% %%plot results

% %% 1. Plot combined distributions of MINIMUM values across all animals
% allRedMin = [];
% allGreenMin = [];
% allBlueMin = [];
% 
% animalNames = fieldnames(contrastMinMaxVals);
% 
% for i = 1:numel(animalNames)
%     thisAnimal = contrastMinMaxVals.(animalNames{i});
%     allRedMin   = [allRedMin; thisAnimal.red(:,1)];
%     allGreenMin = [allGreenMin; thisAnimal.green(:,1)];
%     allBlueMin  = [allBlueMin; thisAnimal.blue(:,1)];
% end
% 
% figure('Name','Combined Minimum Contrast Distributions Across All Mice','NumberTitle','off');
% subplot(3,1,1); histogram(allRedMin, 30); title('Red Channel (Min Values)'); xlabel('Min Intensity'); ylabel('Count');
% subplot(3,1,2); histogram(allGreenMin, 30); title('Green Channel (Min Values)'); xlabel('Min Intensity'); ylabel('Count');
% subplot(3,1,3); histogram(allBlueMin, 30); title('Blue Channel (Min Values)'); xlabel('Min Intensity'); ylabel('Count');
% sgtitle('Min Contrast Distributions Across All Mice');
% 
% animalNames = fieldnames(contrastMinMaxVals);
% numAnimals = numel(animalNames);
% cols = ceil(sqrt(numAnimals));
% rows = ceil(numAnimals / cols);
% 
% %% RED Channel
% figure('Name','Red Channel - Min Contrast per Mouse','NumberTitle','off');
% for i = 1:numAnimals
%     name = animalNames{i};
%     redVals = contrastMinMaxVals.(name).red(:,1);  % Min values only
% 
%     subplot(rows, cols, i);
%     histogram(redVals, 15, 'FaceColor', 'r');
%     title(name, 'Interpreter', 'none');
%     xlabel('Min Intensity'); ylabel('Count');
% end
% sgtitle('Min Contrast Distribution per Mouse - RED Channel');
% 
% %% GREEN Channel
% figure('Name','Green Channel - Min Contrast per Mouse','NumberTitle','off');
% for i = 1:numAnimals
%     name = animalNames{i};
%     greenVals = contrastMinMaxVals.(name).green(:,1);  % Min values only
% 
%     subplot(rows, cols, i);
%     histogram(greenVals, 15, 'FaceColor', 'g');
%     title(name, 'Interpreter', 'none');
%     xlabel('Min Intensity'); ylabel('Count');
% end
% sgtitle('Min Contrast Distribution per Mouse - GREEN Channel');
% 
% %% BLUE Channel
% figure('Name','Blue Channel - Min Contrast per Mouse','NumberTitle','off');
% for i = 1:numAnimals
%     name = animalNames{i};
%     blueVals = contrastMinMaxVals.(name).blue(:,1);  % Min values only
% 
%     subplot(rows, cols, i);
%     histogram(blueVals, 15, 'FaceColor', 'b');
%     title(name, 'Interpreter', 'none');
%     xlabel('Min Intensity'); ylabel('Count');
% end
% sgtitle('Min Contrast Distribution per Mouse - BLUE Channel');
% 
% %%Box plots
% animalNames = fieldnames(contrastMinMaxVals);
% numAnimals = numel(animalNames);
% 
% allMins = [];
% groupLabels = {};
% animalLabels = {};
% 
% for i = 1:numAnimals
%     name = animalNames{i};
%     redVals   = contrastMinMaxVals.(name).red(:,1);   % Min values
%     greenVals = contrastMinMaxVals.(name).green(:,1);
%     blueVals  = contrastMinMaxVals.(name).blue(:,1);
% 
%     allMins = [allMins; redVals; greenVals; blueVals];
% 
%     groupLabels = [groupLabels; ...
%         repmat({'Red'}, length(redVals), 1); ...
%         repmat({'Green'}, length(greenVals), 1); ...
%         repmat({'Blue'}, length(blueVals), 1)];
% 
%     animalLabels = [animalLabels; ...
%         repmat({name}, length(redVals) + length(greenVals) + length(blueVals), 1)];
% end
% 
% % Combine labels for grouped boxplot
% combinedLabels = strcat(animalLabels, '_', groupLabels);
% 
% % Create figure
% figure('Name','Min Contrast Boxplots per Mouse and Channel','NumberTitle','off');
% boxplot(allMins, combinedLabels, 'LabelOrientation', 'inline', 'Whisker', 1.5);
% 
% title('Min Contrast Values by Animal and Channel');
% ylabel('Min Intensity');
% xtickangle(45);
% grid on;
% 
% % OPTIONAL: Annotate std and variance
% hold on
% uniqueLabels = unique(combinedLabels, 'stable');
% for i = 1:length(uniqueLabels)
%     thisVals = allMins(strcmp(combinedLabels, uniqueLabels{i}));
%     if isempty(thisVals), continue; end
%     mu = mean(thisVals);
%     sigma = std(thisVals);
%     varVal = var(thisVals);
% 
%     % Position label just above top whisker
%     yPos = max(thisVals) + 5;  % adjust padding if needed
%     text(i, yPos, sprintf('\\sigma=%.1f\nvar=%.1f', sigma, varVal), ...
%         'HorizontalAlignment', 'center', 'FontSize', 8);
% end
% hold off;
% 
% 
