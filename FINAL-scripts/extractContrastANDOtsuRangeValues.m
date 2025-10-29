%%this extracts the contrast range values from contrast logs obtained from FIJI macros 
% UPDATED 10/1/2025
% 


clear all
clc

txtDirec = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED\LP_Threshold_Logs';
txtList = dir(fullfile(txtDirec,'*.txt'));

sliceRange = readtable(fullfile(txtDirec,'RangeOfRelevantSections.xlsx'));

contrastMinMaxVals = struct();

for i = 1:length(txtList)
    fileName = txtList(i).name;
    filePath = fullfile(txtDirec, fileName);
    
    % Also parse fileName
    tempName = erase(fileName,'Cropped-FINAL_');
    animalName = extractBefore(tempName,'-');
    
    % Read the text file as a table
    dataTable = readtable(filePath, 'Delimiter', '\t' , 'ReadVariableNames', false); % Adjust delimiter as needed
    
    % Now I want to go through the table and extract only the variables I
    % want.
    thisAnimalSliceRange = sliceRange(strcmp(sliceRange.AnimalName, animalName), :);

    % Initialize
    redContrast = {};  redOtsu = {};
    greenContrast = {};  greenOtsu = {};
    blueContrast = {};  blueOtsu = {};
    
    %Turn Contrast and Otsu Data into separate lists.
    for j = 1:height(dataTable)
        line = dataTable{j,1}{1};
        if contains(line,'Red')
            if contains(line, 'Contrast adjusted')
                redContrast{end+1} = line;
            elseif contains(line, 'Otsu Threshold adjusted')
                redOtsu{end+1} = line;
            end
        elseif contains(line,'Green')
            if contains(line, 'Contrast adjusted')
                greenContrast{end+1} = line;
            elseif contains(line, 'Otsu Threshold adjusted')
                greenOtsu{end+1} = line;
            end
        elseif contains(line,'Blue')
            if contains(line, 'Contrast adjusted')
                blueContrast{end+1} = line;
            elseif contains(line, 'Otsu Threshold adjusted')
                blueOtsu{end+1} = line;
            end
        end
    end
    % Turn all into column vectors for convenience (as in your code)
    redContrast = redContrast'; greenContrast = greenContrast'; blueContrast = blueContrast';
    redOtsu = redOtsu'; greenOtsu = greenOtsu'; blueOtsu = blueOtsu';
    
    % sanity check, size of red green blue cells should be the same
    assert(length(redContrast) == length(greenContrast)) 
    assert(length(greenContrast) == length(blueContrast)) 
    assert(length(redContrast) == length(blueContrast)) 
    assert(length(redOtsu) == length(greenOtsu)) 
    assert(length(greenOtsu) == length(blueOtsu)) 
    assert(length(blueOtsu) == length(redOtsu)) 
    
    % Now I need to extract individual relevant slice range and then the
    % min and max range values  
    
    %%%%%%%%%%% Red
    sliceNum_red = cellfun(@str2double,regexp(redContrast, '(?<=slice)\d+', 'match')); % extracts slice number
    minValContrast_red = cellfun(@str2double,regexp(redContrast, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
    maxValContrast_red = cellfun(@str2double,regexp(redContrast, '(?<=Max\s*=\s*)\d+', 'match')); % extracts max value

    minValOtsu_red = cellfun(@str2double,regexp(redOtsu, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
    maxValOtsu_red = repmat(255,length(redOtsu),1); % extracts max value
    
    startIdx = find(sliceNum_red == thisAnimalSliceRange.Start);
    endIdx = find(sliceNum_red == thisAnimalSliceRange.Finish);
    
    minContrastValToSave_red = minValContrast_red(startIdx:endIdx);
    maxContrastValToSave_red = maxValContrast_red(startIdx:endIdx);

    minOtsuValToSave_red = minValOtsu_red(startIdx:endIdx);
    maxOtsuValToSave_red = maxValOtsu_red(startIdx:endIdx);
    
    %%%%%%%%%%% Green
    sliceNum_green = cellfun(@str2double,regexp(greenContrast, '(?<=slice)\d+', 'match')); % extracts slice number
    minVal_green = cellfun(@str2double,regexp(greenContrast, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
    maxVal_green = cellfun(@str2double,regexp(greenContrast, '(?<=Max\s*=\s*)\d+', 'match')); % extracts max valu
    
    minValOtsu_green = cellfun(@str2double,regexp(greenOtsu, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
    maxValOtsu_green = repmat(255,length(redOtsu),1); % extracts max value

    startIdx = find(sliceNum_green == thisAnimalSliceRange.Start);
    endIdx = find(sliceNum_green == thisAnimalSliceRange.Finish);
    
    minContrastValToSave_green = minVal_green(startIdx:endIdx);
    maxContrastValToSave_green = maxVal_green(startIdx:endIdx);

    minOtsuValToSave_green = minValOtsu_green(startIdx:endIdx);
    maxOtsuValToSave_green = maxValOtsu_green(startIdx:endIdx);
    
    %%%%%%%%%%% Blue
    sliceNum_blue = cellfun(@str2double,regexp(blueContrast, '(?<=slice)\d+', 'match')); % extracts slice number
    minVal_blue = cellfun(@str2double,regexp(blueContrast, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
    maxVal_blue = cellfun(@str2double,regexp(blueContrast, '(?<=Max\s*=\s*)\d+', 'match')); % extracts max valu
    
    minValOtsu_blue = cellfun(@str2double,regexp(blueOtsu, '(?<=Min\s*=\s*)\d+', 'match')); % extracts minimumn value
    maxValOtsu_blue = repmat(255,length(redOtsu),1); % extracts max value

    startIdx = find(sliceNum_blue == thisAnimalSliceRange.Start);
    endIdx = find(sliceNum_blue == thisAnimalSliceRange.Finish);
    
    minContrastValToSave_blue = minVal_blue(startIdx:endIdx);
    maxContrastValToSave_blue = maxVal_blue(startIdx:endIdx);

    minOtsuValToSave_blue = minValOtsu_blue(startIdx:endIdx);
    maxOtsuValToSave_blue = maxValOtsu_blue(startIdx:endIdx);
    
    % Save everything into a structure
    contrastMinMaxVals.(animalName).red = [minContrastValToSave_red maxContrastValToSave_red];
    contrastMinMaxVals.(animalName).green = [minContrastValToSave_green maxContrastValToSave_green];
    contrastMinMaxVals.(animalName).blue = [minContrastValToSave_blue maxContrastValToSave_blue];

    otsuMinMaxVals.(animalName).red = [minOtsuValToSave_red maxOtsuValToSave_red];
    otsuMinMaxVals.(animalName).green = [minOtsuValToSave_green maxOtsuValToSave_green];
    otsuMinMaxVals.(animalName).blue = [minOtsuValToSave_blue maxOtsuValToSave_blue];
end

%%%%STATS

%%Process basic stats about either contrast or otsue Minimum values:
MinMaxVals = contrastMinMaxVals; %%change this!

% Preallocate containers
animalNames = fieldnames(MinMaxVals);
nAnimals = numel(animalNames);

% Initialize arrays
statsRed = [];
statsGreen = [];
statsBlue = [];

for i = 1:nAnimals
    name = animalNames{i};
    
    redVals = MinMaxVals.(name).red(:,1);
    greenVals = MinMaxVals.(name).green(:,1);
    blueVals = MinMaxVals.(name).blue(:,1);
    
    % %%remove any entries in the structures with values below 10
    % redVals   = redVals(redVals   > 10);
    % greenVals = greenVals(greenVals > 10);
    % blueVals  = blueVals(blueVals  > 10);

    % Compute stats for each channel
    statsRed = [statsRed; ...
        mean(redVals), mode(redVals), median(redVals), ...
        prctile(redVals, 0), prctile(redVals, 25), prctile(redVals, 50), prctile(redVals, 75), prctile(redVals, 100)];
    
    statsGreen = [statsGreen; ...
        mean(greenVals), mode(greenVals), median(greenVals), ...
        prctile(greenVals, 0), prctile(greenVals, 25), prctile(greenVals, 50), prctile(greenVals, 75), prctile(greenVals, 100)];
    
    statsBlue = [statsBlue; ...
        mean(blueVals), mode(blueVals), median(blueVals), ...
        prctile(blueVals, 0), prctile(blueVals, 25), prctile(blueVals, 50), prctile(blueVals, 75), prctile(blueVals, 100)];
end

% Create tables
statNames = {'Mean', 'Mode', 'Median', 'Min', 'Q1', 'Q2', 'Q3', 'Max'};

redStatsTable = array2table(statsRed, 'VariableNames', statNames, 'RowNames', animalNames);
greenStatsTable = array2table(statsGreen, 'VariableNames', statNames, 'RowNames', animalNames);
blueStatsTable = array2table(statsBlue, 'VariableNames', statNames, 'RowNames', animalNames);

% Display tables
disp('RED Channel Statistics:');
disp(redStatsTable);

disp('GREEN Channel Statistics:');
disp(greenStatsTable);

disp('BLUE Channel Statistics:');
disp(blueStatsTable);



%%plot results

%% 1. Plot combined distributions of MINIMUM values across all animals
allRedMin = [];
allGreenMin = [];
allBlueMin = [];

animalNames = fieldnames(MinMaxVals);

for i = 1:numel(animalNames)
    thisAnimal = MinMaxVals.(animalNames{i});
    allRedMin   = [allRedMin; thisAnimal.red(:,1)];
    allGreenMin = [allGreenMin; thisAnimal.green(:,1)];
    allBlueMin  = [allBlueMin; thisAnimal.blue(:,1)];
end

figure('Name','Combined Minimum Contrast Distributions Across All Mice','NumberTitle','off');
subplot(3,1,1); histogram(allRedMin, 30); title('Red Channel (Min Values)'); xlabel('Min Intensity'); ylabel('Count');
subplot(3,1,2); histogram(allGreenMin, 30); title('Green Channel (Min Values)'); xlabel('Min Intensity'); ylabel('Count');
subplot(3,1,3); histogram(allBlueMin, 30); title('Blue Channel (Min Values)'); xlabel('Min Intensity'); ylabel('Count');
sgtitle('Min Contrast Distributions Across All Mice');

animalNames = fieldnames(MinMaxVals);
numAnimals = numel(animalNames);
cols = ceil(sqrt(numAnimals));
rows = ceil(numAnimals / cols);

%% RED Channel
figure('Name','Red Channel - Min Contrast per Mouse','NumberTitle','off');
for i = 1:numAnimals
    name = animalNames{i};
    redVals = MinMaxVals.(name).red(:,1);  % Min values only

    subplot(rows, cols, i);
    histogram(redVals, 15, 'FaceColor', 'r');
    title(name, 'Interpreter', 'none');
    xlabel('Min Intensity'); ylabel('Count');
end
sgtitle('Min Contrast Distribution per Mouse - RED Channel');

%% GREEN Channel
figure('Name','Green Channel - Min Contrast per Mouse','NumberTitle','off');
for i = 1:numAnimals
    name = animalNames{i};
    greenVals = MinMaxVals.(name).green(:,1);  % Min values only

    subplot(rows, cols, i);
    histogram(greenVals, 15, 'FaceColor', 'g');
    title(name, 'Interpreter', 'none');
    xlabel('Min Intensity'); ylabel('Count');
end
sgtitle('Min Contrast Distribution per Mouse - GREEN Channel');

%% BLUE Channel
figure('Name','Blue Channel - Min Contrast per Mouse','NumberTitle','off');
for i = 1:numAnimals
    name = animalNames{i};
    blueVals = MinMaxVals.(name).blue(:,1);  % Min values only

    subplot(rows, cols, i);
    histogram(blueVals, 15, 'FaceColor', 'b');
    title(name, 'Interpreter', 'none');
    xlabel('Min Intensity'); ylabel('Count');
end
sgtitle('Min Contrast Distribution per Mouse - BLUE Channel');

%%Box plots
animalNames = fieldnames(MinMaxVals);
numAnimals = numel(animalNames);

allMins = [];
groupLabels = {};
animalLabels = {};

for i = 1:numAnimals
    name = animalNames{i};
    redVals   = MinMaxVals.(name).red(:,1);   % Min values
    greenVals = MinMaxVals.(name).green(:,1);
    blueVals  = MinMaxVals.(name).blue(:,1);
    
    allMins = [allMins; redVals; greenVals; blueVals];
    
    groupLabels = [groupLabels; ...
        repmat({'Red'}, length(redVals), 1); ...
        repmat({'Green'}, length(greenVals), 1); ...
        repmat({'Blue'}, length(blueVals), 1)];
    
    animalLabels = [animalLabels; ...
        repmat({name}, length(redVals) + length(greenVals) + length(blueVals), 1)];
end

% Combine labels for grouped boxplot
combinedLabels = strcat(animalLabels, '_', groupLabels);

% Create figure
figure('Name','Min Contrast Boxplots per Mouse and Channel','NumberTitle','off');
boxplot(allMins, combinedLabels, 'LabelOrientation', 'inline', 'Whisker', 1.5);

title('Min Contrast Values by Animal and Channel');
ylabel('Min Intensity');
xtickangle(45);
grid on;

% OPTIONAL: Annotate std and variance
hold on
uniqueLabels = unique(combinedLabels, 'stable');
for i = 1:length(uniqueLabels)
    thisVals = allMins(strcmp(combinedLabels, uniqueLabels{i}));
    if isempty(thisVals), continue; end
    mu = mean(thisVals);
    sigma = std(thisVals);
    varVal = var(thisVals);

    % Position label just above top whisker
    yPos = max(thisVals) + 5;  % adjust padding if needed
    text(i, yPos, sprintf('\\sigma=%.1f\nvar=%.1f', sigma, varVal), ...
        'HorizontalAlignment', 'center', 'FontSize', 8);
end
hold off;


