% Define folders
logDir = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED\Threshold_Logs';
roiZipDir = fullfile(logDir, 'ROIs');
outputFile = fullfile(logDir, 'Threshold_Minima_Summary_ROI_IndexFiltered2.xlsx');

% Get log files
logFiles = dir(fullfile(logDir, '*.txt'));

% Start output with dynamic headers
output = {};
output{1,1} = 'File';
rowIdx = 2;

for i = 1:length(logFiles)
    fileName = logFiles(i).name;
    filePath = fullfile(logDir, fileName);
    fileContent = fileread(filePath);

    % Match NT base (e.g., NTARDB4)
    match = regexp(fileName, '(NT[^-_\\s]*)', 'match', 'once');
    if isempty(match), continue; end
    roiBase = match;

    % Find ROI .zip file
    roiZipFile = dir(fullfile(roiZipDir, [roiBase '*.zip']));
    if isempty(roiZipFile), continue; end
    roiZipPath = fullfile(roiZipDir, roiZipFile(1).name);

    % Extract slice indices from ROI .zip contents
    zipContents = unzip(roiZipPath, tempdir);
    roiFiles = dir(fullfile(tempdir, '*.roi'));
    roiIndices = [];

    for k = 1:length(roiFiles)
        roiMatch = regexp(roiFiles(k).name, '(\d+)', 'tokens', 'once');
        if ~isempty(roiMatch)
            roiIndices(end+1) = str2double(roiMatch{1});
        end
    end
    roiIndices = unique(roiIndices);
    delete(fullfile(tempdir, '*.roi'));  % Clean up

    if isempty(roiIndices), continue; end

    % Extract all minima by slice and color
    redMatches = regexp(fileContent, 'Red slice(\d+)-Contrast adjusted: Min = (\d+)', 'tokens');
    greenMatches = regexp(fileContent, 'Green slice(\d+)-Contrast adjusted: Min = (\d+)', 'tokens');
    blueMatches = regexp(fileContent, 'Blue slice(\d+)-Contrast adjusted: Min = (\d+)', 'tokens');

    % Convert to index → value map
    redMap = containers.Map('KeyType', 'int32', 'ValueType', 'int32');
    for r = 1:length(redMatches)
        idx = str2double(redMatches{r}{1});
        val = str2double(redMatches{r}{2});
        redMap(idx) = val;
    end
    greenMap = containers.Map('KeyType', 'int32', 'ValueType', 'int32');
    for g = 1:length(greenMatches)
        idx = str2double(greenMatches{g}{1});
        val = str2double(greenMatches{g}{2});
        greenMap(idx) = val;
    end
    blueMap = containers.Map('KeyType', 'int32', 'ValueType', 'int32');
    for b = 1:length(blueMatches)
        idx = str2double(blueMatches{b}{1});
        val = str2double(blueMatches{b}{2});
        blueMap(idx) = val;
    end

    % Generate headers if not already present
    if size(output,2) < 1 + 3*length(roiIndices)
        header = {'File'};
        header = [header, ...
                  arrayfun(@(i) sprintf('Red_%d', i), roiIndices, 'UniformOutput', false), ...
                  arrayfun(@(i) sprintf('Green_%d', i), roiIndices, 'UniformOutput', false), ...
                  arrayfun(@(i) sprintf('Blue_%d', i), roiIndices, 'UniformOutput', false)];
        output(1,1:length(header)) = header;
    end

    % Fill row
    row = cell(1, 1 + 3*length(roiIndices));
    row{1} = fileName;
    for j = 1:length(roiIndices)
        idx = roiIndices(j);
        if isKey(redMap, idx), row{1+j} = redMap(idx); else, row{1+j} = NaN; end
        if isKey(greenMap, idx), row{1+j+length(roiIndices)} = greenMap(idx); else, row{1+j+length(roiIndices)} = NaN; end
        if isKey(blueMap, idx), row{1+j+2*length(roiIndices)} = blueMap(idx); else, row{1+j+2*length(roiIndices)} = NaN; end
    end

    % Add to output
    output(rowIdx,1:length(row)) = row;
    rowIdx = rowIdx + 1;
end

% Write to Excel
writecell(output, outputFile);
fprintf('✅ Done! Saved filtered minima per ROI slice to:\n%s\n', outputFile);
