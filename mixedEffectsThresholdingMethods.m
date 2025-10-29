clear all
close all
clc

load('varyingThresholdStruct.mat', 'varyingThresholdStruct');

animalNames = fieldnames(varyingThresholdStruct);

% Initialize table variables
animalList = {};
thresholdList = {};
rawIntDenList = {};
colorList = {};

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

        for t = 1:length(thresholdTypes)
            thisType = thresholdTypes{t};

            if ~isfield(varyingThresholdStruct.(animal).(color), thisType)
                continue;
            end

            thisData = varyingThresholdStruct.(animal).(color).(thisType).rawIntDen;
            if isempty(thisData)
                continue;
            end

            % Store each slice's data
            for i = 1:length(thisData)
                animalList{end+1,1} = animal;
                colorList{end+1,1} = color;
                thresholdList{end+1,1} = thisType;
                rawIntDenList{end+1,1} = thisData(i);
            end
        end
    end
end

% Create table
T = table;
T.Animal = categorical(animalList);
T.Color = categorical(colorList);
T.ThresholdType = categorical(thresholdList);
T.RawIntDen = cell2mat(rawIntDenList);

% Reorder ThresholdType so 'original' is the reference
T.ThresholdType = reordercats(T.ThresholdType, ['original', setdiff(categories(T.ThresholdType), 'original')']);

% Fit model with random intercept for animal
lme = fitlme(T, 'RawIntDen ~ ThresholdType + (1|Animal) + (1|Color)');
disp(lme)

% Optional: ANOVA table
anovaTable = anova(lme);
disp(anovaTable)

coefCI = coefCI(lme);
coefTable = lme.Coefficients;
errorbar(1:height(coefTable), coefTable.Estimate, ...
         coefTable.Estimate - coefCI(:,1), ...
         coefCI(:,2) - coefTable.Estimate, 'o');
set(gca, 'XTickLabel', coefTable.Name);
xtickangle(45);
ylabel('Effect on RawIntDen vs Original');
title('Mixed Effects Model Estimates with 95% CI');




