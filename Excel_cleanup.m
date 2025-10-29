% INPUT AND OUTPUT FILES
inputFile = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED\Threshold_Logs\Threshold_Minima_Summary_PerSlice.xlsx';
outputFile = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED\Threshold_Logs\Threshold_Minima_Filtered_ByDynamicIndex.xlsx';

% READ DATA
raw = readtable(inputFile);
header = raw(1,:);
data = raw(2:end,:);

% Assume:
% Column A = File
% Column C = StartIdx
% Column D = EndIdx
startIdx_col = 3; % Column C
endIdx_col = 4;   % Column D

% Identify column index for each channel
keepAlwaysCols = 1:4;  % File, (unused B), StartIdx, EndIdx
channelCols = cellfun(@(h) ~isempty(regexp(h, '(Red|Green|Blue)_(\d+)', 'once')), header);
channelIndices = find(channelCols);

% Prepare output: header first
output = {};
output(1,:) = header(keepAlwaysCols | channelCols);  % Initial header placeholder

% Loop through each row
for r = 1:size(data,1)
    row = data(r,:);
    startIdx = row{startIdx_col};
    endIdx = row{endIdx_col};

    if ~isnumeric(startIdx) || ~isnumeric(endIdx), continue; end

    keep = false(size(header));
    keep(keepAlwaysCols) = true;  % Always keep file info

    for c = channelIndices
        colLabel = header{c};
        token = regexp(colLabel, '(Red|Green|Blue)_(\d+)', 'tokens', 'once');
        if ~isempty(token)
            sliceNum = str2double(token{2});
            if sliceNum >= startIdx && sliceNum <= endIdx
                keep(c) = true;
            end
        end
    end

    % Add filtered row to output
    output(end+1, :) = row(keep);
end

% Write to Excel
writecell(output, outputFile);
fprintf('✅ Done! Filtered based on per-row slice index range. Output saved to:\n%s\n', outputFile);
