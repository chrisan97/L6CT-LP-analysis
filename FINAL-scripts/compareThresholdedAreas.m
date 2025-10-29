% Set top-level directory
clear all
clc

topFolder = 'G:\Threshold_analyses';  % Replace with your path
sliceRangeDirec = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED\Threshold_Logs';

%
sliceRange = readtable(fullfile(sliceRangeDirec,'RangeOfRelevantSections.xlsx'));

% Get list of all Excel files in subfolders
animalFolders = dir(topFolder);
animalDirs = animalFolders([animalFolders.isdir] & ~ismember({animalFolders.name}, {'.', '..','old'}));

varyingThresholdStruct = struct();
areaValSanityCheck = 120.48;

% Loop through each animal folder
for i = 1:length(animalDirs)
    animalName = animalDirs(i).name;
    animalPath = fullfile(topFolder,animalName);
    % Loop through GREEN or RED
    for j = [1 2]
        if j == 1
            colorName = 'RED';
            animalColorPath = fullfile(animalPath,colorName);
        elseif j == 2
            colorName = 'GREEN';
            animalColorPath = fullfile(animalPath,colorName);
        end
        
        % Loop through each excel file in each animal folder
        csvFiles = dir(fullfile(animalColorPath,'*.csv'));
        for k = 1:length(csvFiles)
            csvName = csvFiles(k).name; 
            csvPath = fullfile(animalColorPath,csvName);

            % Parse csv Name to extract the threshold assignment we want
            parts = split(csvName, '-');
            thresholdType = parts{2};

            % Read the csv file
            tempThresholdTable = readtable(csvPath);

            % Figure out indices for sections to keep
            sliceNumbers = tempThresholdTable.Var1;
            thisAnimalSliceRange = sliceRange(strcmp(sliceRange.AnimalName, animalName), :);
            startIdx = find(sliceNumbers == thisAnimalSliceRange.Start);
            endIdx = find(sliceNumbers == thisAnimalSliceRange.Finish);

            % these are the variables that we want to save
            thisCSV_xArea = tempThresholdTable.x_Area(startIdx:endIdx);
            thisCSV_RawIntDen = tempThresholdTable.RawIntDen(startIdx:endIdx);

            % just sanity check
            assert(unique(tempThresholdTable.Area) == areaValSanityCheck);

            %Save into a structure
            varyingThresholdStruct.(animalName).(colorName).(thresholdType).xArea = thisCSV_xArea;
            varyingThresholdStruct.(animalName).(colorName).(thresholdType).rawIntDen = thisCSV_RawIntDen;
        end
    end
end

%save structure
varyingThresholdStruct.name = 'varyingThresholdStruct';
save('varyingThresholdStruct.mat', 'varyingThresholdStruct');  % Saves structure to disk


% 
% for k = 1:length(fileList)
%     fileName = fileList(k).name;
%     filePath = fullfile(fileList(k).folder, fileList(k).name);
%     
%     %Parse filename
%     tempName = erase(fileName,'Cropped-FINAL-');
%     tempSplit = strsplit(tempName,'-');
%     animalName = tempSplit{1,2};
%     color = regexp(fileName, '_(\w+)_IntensityMeasurementsResults', 'tokens');
%     color = string(color);
%     thresholdType = regexp(fileName, '_(\w+)_\w+_IntensityMeasurementsResults', 'tokens');
%     thresholdType = string(thresholdType);
%     
%     % Read the Excel file (you can specify sheet if needed)
%     data = readtable(filePath);
%     
%     % Now I want to go through the table and extract only the variables I
%     % want.
%     thisAnimalSliceRange = sliceRange(strcmp(sliceRange.AnimalName, animalName), :);
% 
%     % extract slice numbers:
%     % Extract last number from each entry in the 2nd column
%     colData = data{:,2};  % assuming 2nd column contains strings
%     sliceNumbers = zeros(height(data),1);
%     for i = 1:height(data)
%         tokens = regexp(colData{i}, '-slice(\d+)\.tif$', 'tokens');
%         if ~isempty(tokens)
%             sliceNumbers(i) = str2double(tokens{1}{1});
%         else
%             sliceNumbers(i) = NaN;  % in case there's no number
%         end
%     end
%     
%     startIdx = find(sliceNumbers == thisAnimalSliceRange.Start);
%     endIdx = find(sliceNumbers == thisAnimalSliceRange.Finish);
%     
%     xArea = data.x_Area(startIdx:endIdx);
%     
%     %Save into a structure
%     varyingThresholdStruct.(animalName).(color).(thresholdType) = xArea;
%     
% end
