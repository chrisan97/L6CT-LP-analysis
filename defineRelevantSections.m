%% written by Sam Bronckers 10/28/2025 using Claude
% Commented by Chris (Seong Yeol) An 10/29/25 
% san11@jh.edu
%
% This code reads .roi files and extracts the slice numbers that the roi
% has been drawn
%

%% First receive input from user and set appropriate variables
region = getRegionFromUser(); % take in dialog input from user

% Main script to process ROI files
base_dir = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED';

% Get all ROI data
roi_data = parseNTFolders(base_dir, region); % this code iteratively checks all subfolders and extracts ROI data

% Process only valid ROI files
valid_rois = roi_data([roi_data.exists]);

for i = 1:length(valid_rois) % for animals with valid rois
    roi_path = valid_rois(i).roi_path;
    [folder, filename, ext] = fileparts(roi_path);
    
    fprintf('\nProcessing %d/%d: %s\n', i, length(valid_rois), filename);
    
    try
        % Check file size
        file_info = dir(roi_path);
        fprintf('  File size: %.2f MB\n', file_info.bytes / 1024 / 1024); % this is not necessary but we can include it
        
        % Create temporary directory for extraction
        temp_dir = fullfile(folder, 'temp_roi_extract');
        if isfolder(temp_dir)
            rmdir(temp_dir, 's');
        end
        mkdir(temp_dir);
        
        % Unzip ROI file
        unzip(roi_path, temp_dir); % temporarily extract the folder
        
        % Find all .roi files and extract slice numbers
        roi_files = dir(fullfile(temp_dir, '*.roi'));
        slice_numbers = [];
        slice_files = {};
        
        for j = 1:length(roi_files)
            % Try multiple patterns to extract slice number
            patterns = {
                [region '-slice-(\d+)\.roi'],  % LP-slice-3.roi or LP-slice-003.roi
                'slice-(\d+)\.roi',             % slice-3.roi or slice-003.roi
                '-(\d+)\.roi',                  % -3.roi or -003.roi
                '_(\d+)\.roi',                  % _3.roi or _003.roi
                '(\d+)\.roi'                    % 3.roi or 003.roi
            };
            
            slice_num = [];
            for p = 1:length(patterns)
                tokens = regexp(roi_files(j).name, patterns{p}, 'tokens');
                if ~isempty(tokens)
                    % Convert to number (handles both '3' and '003')
                    slice_num = str2double(tokens{1}{1});
                    break;
                end
            end
            
            if ~isempty(slice_num) && ~isnan(slice_num)
                slice_numbers(end+1) = slice_num;
                slice_files{end+1} = roi_files(j).name;
            else
                fprintf('  Warning: Could not extract slice number from: %s\n', roi_files(j).name);
            end
        end
        
        % Add slice range to structure
        if ~isempty(slice_numbers)
            valid_rois(i).slice_min = min(slice_numbers);
            valid_rois(i).slice_max = max(slice_numbers);
            valid_rois(i).slice_count = length(slice_numbers);
            valid_rois(i).slice_numbers = sort(unique(slice_numbers));
            valid_rois(i).slice_files = slice_files;
            
            % Check if numbers were zero-padded
            if any(cellfun(@(x) contains(x, '00'), slice_files))
                fprintf('  Slice range: %d to %d (Total: %d slices) [zero-padded format detected]\n', ...
                    valid_rois(i).slice_min, valid_rois(i).slice_max, valid_rois(i).slice_count);
            else
                fprintf('  Slice range: %d to %d (Total: %d slices)\n', ...
                    valid_rois(i).slice_min, valid_rois(i).slice_max, valid_rois(i).slice_count);
            end
            
            % Check for missing slices in sequence
            expected_slices = valid_rois(i).slice_min:valid_rois(i).slice_max;
            missing_slices = setdiff(expected_slices, valid_rois(i).slice_numbers);
            if ~isempty(missing_slices)
                fprintf('  Warning: Missing slices in sequence: %s\n', num2str(missing_slices));
            end
        else
            valid_rois(i).slice_min = NaN;
            valid_rois(i).slice_max = NaN;
            valid_rois(i).slice_count = 0;
            valid_rois(i).slice_numbers = [];
            valid_rois(i).slice_files = {};
            fprintf('  No valid slice files found\n');
        end
        
        % Clean up
        rmdir(temp_dir, 's');
        
    catch ME
        fprintf('  Error processing file: %s\n', ME.message);
        valid_rois(i).slice_min = NaN;
        valid_rois(i).slice_max = NaN;
        valid_rois(i).slice_count = 0;
        valid_rois(i).slice_numbers = [];
        valid_rois(i).slice_files = {};
    end
end

% Update the original roi_data structure with the slice information
for i = 1:length(valid_rois)
    % Find the corresponding entry in roi_data
    idx = strcmp({roi_data.roi_path}, valid_rois(i).roi_path);
    if any(idx)
        roi_data(idx).slice_min = valid_rois(i).slice_min;
        roi_data(idx).slice_max = valid_rois(i).slice_max;
        roi_data(idx).slice_count = valid_rois(i).slice_count;
        roi_data(idx).slice_numbers = valid_rois(i).slice_numbers;
        roi_data(idx).slice_files = valid_rois(i).slice_files;
    end
end

% Display summary
fprintf('\n=== SLICE RANGE SUMMARY ===\n');
for i = 1:length(valid_rois)
    if ~isnan(valid_rois(i).slice_min)
        fprintf('%s: Slices %d-%d (n=%d)\n', ...
            valid_rois(i).nt_folder, ...
            valid_rois(i).slice_min, ...
            valid_rois(i).slice_max, ...
            valid_rois(i).slice_count);
    else
        fprintf('%s: No valid slices found\n', valid_rois(i).nt_folder);
    end
end

% Overall statistics
valid_slice_data = valid_rois(~isnan([valid_rois.slice_min]));
if ~isempty(valid_slice_data)
    fprintf('\n=== OVERALL STATISTICS ===\n');
    fprintf('Overall slice range: %d to %d\n', ...
        min([valid_slice_data.slice_min]), ...
        max([valid_slice_data.slice_max]));
    fprintf('Average slices per sample: %.1f\n', ...
        mean([valid_slice_data.slice_count]));
    
    % Check for consistency in numbering format
    all_counts = [valid_slice_data.slice_count];
    all_ranges = arrayfun(@(x) x.slice_max - x.slice_min + 1, valid_slice_data);
    inconsistent = find(all_counts ~= all_ranges);
    if ~isempty(inconsistent)
        fprintf('\nWarning: %d samples have non-consecutive slice numbers\n', length(inconsistent));
    end
end

% Save results to specified location
save_dir = fullfile('E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED\Threshold_Logs', ...
                    sprintf('%s_Threshold_Logs', region));

% Create directory if it doesn't exist
if ~isfolder(save_dir)
    mkdir(save_dir);
end

% Save MAT file
mat_filename = sprintf('roi_analysis_%s_%s.mat', region, datestr(now, 'yyyymmdd_HHMMSS'));
save(fullfile(save_dir, mat_filename), 'roi_data', 'valid_rois');
fprintf('\nResults saved to: %s\n', fullfile(save_dir, mat_filename));

% Export to CSV for easy viewing
exportSliceRangesToCSV(valid_rois, region, save_dir);

function region = getRegionFromUser()
    % Simple dialog to get region from user
    
    prompt = {'Enter region name (e.g., LP, MD, VPM, Po):'};
    dlgtitle = 'Region Selection';
    dims = [1 50];
    definput = {'LP'};  % Default value
    
    answer = inputdlg(prompt, dlgtitle, dims, definput);
    
    if isempty(answer)
        error('No region specified. Operation cancelled.');
    else
        region = strtrim(answer{1});  % Remove any whitespace
        fprintf('Selected region: %s\n', region);
    end
end

function roi_data = parseNTFolders(base_dir, region)
    % Function to parse NT folders and find ROI paths (without unzipping)
    
    % Handle input arguments
    if nargin < 1 || isempty(base_dir)
        base_dir = 'E:\ABBA\!FINAL_ABBA-ALIGNMENT\!TO_BE_ANALYZED';
    end
    
    if nargin < 2 || isempty(region)
        region = 'LP'; % Default region
    end
    
    % Validate base directory
    if ~isfolder(base_dir)
        error('Base directory does not exist: %s', base_dir);
    end
    
    % Find all NT folders
    nt_folders = dir(fullfile(base_dir, 'NT*'));
    nt_folders = nt_folders([nt_folders.isdir]);
    
    % Initialize structure array to store results
    roi_data = struct('nt_folder', {}, 'region', {}, 'roi_path', {}, ...
                      'exists', {}, 'folder_structure', {});
    
    fprintf('Scanning %d NT folders for region: %s...\n\n', length(nt_folders), region);
    
    for i = 1:length(nt_folders)
        % Current NT folder
        nt_name = nt_folders(i).name;
        nt_path = fullfile(base_dir, nt_name);
        
        % Try both naming conventions for the analysis folder
        analysis_folders = {'thalamus_border_analysis', 'thalamus-border-analysis'};
        path_found = false;
        
        for af = 1:length(analysis_folders)
            % Expected path structure
            expected_structure = {
                nt_path,
                fullfile(nt_path, analysis_folders{af}),
                fullfile(nt_path, analysis_folders{af}, region)
            };
            
            % Check if this path exists
            if all(cellfun(@isfolder, expected_structure))
                path_found = true;
                roi_data(i).folder_structure = expected_structure;
                region_folder = expected_structure{3};
                break;
            end
        end
        
        % Store basic data
        roi_data(i).nt_folder = nt_name;
        roi_data(i).region = region;
        
        if path_found
            % Look for ROI file
            roi_pattern = sprintf('*-%s-ROI.zip', region);
            roi_files = dir(fullfile(region_folder, roi_pattern));
            
            if ~isempty(roi_files)
                roi_data(i).roi_path = fullfile(region_folder, roi_files(1).name);
                roi_data(i).exists = true;
                fprintf('✓ %s: Found %s ROI file\n', nt_name, region);
            else
                roi_data(i).roi_path = '';
                roi_data(i).exists = false;
                fprintf('✗ %s: No %s ROI file found in %s\n', nt_name, region, region_folder);
            end
        else
            roi_data(i).roi_path = '';
            roi_data(i).exists = false;
            roi_data(i).folder_structure = {};
            fprintf('✗ %s: No valid folder structure found for %s\n', nt_name, region);
            
            % Debug: Show what folders exist
            subfolders = dir(fullfile(nt_path, '*'));
            subfolders = subfolders([subfolders.isdir] & ~ismember({subfolders.name}, {'.', '..'}));
            if ~isempty(subfolders)
                fprintf('  Available folders: %s\n', strjoin({subfolders.name}, ', '));
            end
        end
    end
    
    % Summary
    fprintf('\n=== SUMMARY for %s ===\n', region);
    fprintf('Total NT folders: %d\n', length(roi_data));
    fprintf('Folders with valid %s ROI files: %d\n', region, sum([roi_data.exists]));
end

function exportSliceRangesToCSV(roi_data, region, save_dir)
    % Export slice ranges to CSV file
    
    if isempty(roi_data)
        return;
    end
    
    % Use current directory if save_dir not provided
    if nargin < 3
        save_dir = pwd;
    end
    
    % Create table
    nt_folders = {roi_data.nt_folder}';
    slice_mins = [roi_data.slice_min]';
    slice_maxs = [roi_data.slice_max]';
    slice_counts = [roi_data.slice_count]';
    
    T = table(nt_folders, slice_mins, slice_maxs, slice_counts, ...
        'VariableNames', {'Sample', 'MinSlice', 'MaxSlice', 'TotalSlices'});
    
    % Save to CSV in specified directory
    csv_filename = sprintf('slice_ranges_%s_%s.csv', region, datestr(now, 'yyyymmdd_HHMMSS'));
    csv_filepath = fullfile(save_dir, csv_filename);
    writetable(T, csv_filepath);
    fprintf('Slice ranges exported to: %s\n', csv_filepath);
end