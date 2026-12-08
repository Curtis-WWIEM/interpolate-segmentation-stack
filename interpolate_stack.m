function interpolate_stack()
% INTERPOLATE_STACK
% Interpolate binary image masks between consecutive serial sections
% using linear interpolation of Euclidean signed distance fields.
%
% Material labels can be selected individually or combined into a
% single binary mask before interpolation.
%
% Four intermediate sections between original sections spaced at 120 nm
% give an output axial spacing of 24 nm.
%
% Both original endpoint sections are retained.

    % --- Parameters ---

    input_dir = 'src';
    output_dir = 'dst';

    input_prefix = 'endo_interior';
    output_prefix = 'endo_interp_';

    slice_start = 49;
    slice_end   = 278;

    n_intermediate = 4;

    % Material indices to include.
    % []       = all non-zero material labels.
    % 1        = material 1 only.
    % [1 2]    = union of materials 1 and 2.
    material_indices = 1;

    % Crop rectangle: [x y width height].
    % Set to [] to disable cropping.
    crop_rectangle = [1231 1943 1852 2502];

    % --- Validate parameters ---

    assert(slice_start <= slice_end, ...
        'slice_start must be less than or equal to slice_end.');

    assert(n_intermediate >= 0 && ...
        n_intermediate == round(n_intermediate), ...
        'n_intermediate must be a non-negative integer.');

    assert(isempty(crop_rectangle) || ...
        (isnumeric(crop_rectangle) && ...
        numel(crop_rectangle) == 4 && ...
        all(isfinite(crop_rectangle)) && ...
        all(crop_rectangle(3:4) > 0)), ...
        'crop_rectangle must be [] or [x y width height].');

    assert(isnumeric(material_indices) && ...
        isreal(material_indices) && ...
        all(isfinite(material_indices(:))) && ...
        all(material_indices(:) >= 0) && ...
        all(material_indices(:) == round(material_indices(:))), ...
        'material_indices must be [] or non-negative integer labels.');

    if ~isfolder(input_dir)
        error('Input directory does not exist: %s', input_dir);
    end

    if ~isfolder(output_dir)
        mkdir(output_dir);
    end

    % --- Load and write first original section ---

    this = preprocess_slice(slice_start, input_dir, ...
        input_prefix, crop_rectangle, material_indices);

    img_ct = 1;

    write_slice(this, output_dir, output_prefix, img_ct);

    % --- Set up progress indicator ---

    total_intervals = slice_end - slice_start;

    if total_intervals > 0
        h = waitbar(0, 'Interpolating slices...');
        cleanup = onCleanup(@() close_waitbar(h));
    end

    % --- Process remaining sections ---

    for i = slice_start + 1 : slice_end

        next = preprocess_slice(i, input_dir, ...
            input_prefix, crop_rectangle, material_indices);

        % Check that consecutive sections have matching dimensions.
        if ~isequal(size(this), size(next))
            error('Image dimensions differ between sections %d and %d.', ...
                i - 1, i);
        end

        % Generate intermediate binary masks using signed distance fields.
        interpolated = interp_shape(this, next, n_intermediate);

        % Write intermediate sections.
        for j = 1:n_intermediate
            img_ct = img_ct + 1;

            write_slice(interpolated(:,:,j), output_dir, ...
                output_prefix, img_ct);
        end

        % Write the next original section.
        img_ct = img_ct + 1;

        write_slice(next, output_dir, output_prefix, img_ct);

        % Advance to the next original section.
        this = next;

        % Update progress.
        waitbar((i - slice_start) / total_intervals, h);

    end

    % --- Validate output ---

    expected_count = (slice_end - slice_start + 1) + ...
        n_intermediate * (slice_end - slice_start);

    assert(img_ct == expected_count, ...
        'Unexpected output image count.');

    first_file = fullfile(output_dir, ...
        sprintf('%s%05d.png', output_prefix, 1));

    last_file = fullfile(output_dir, ...
        sprintf('%s%05d.png', output_prefix, img_ct));

    assert(isfile(first_file) && isfile(last_file), ...
        'First or last output image is missing.');

    fprintf('Interpolation complete.\n');
    fprintf('Original sections: %d-%d\n', slice_start, slice_end);
    fprintf('Intermediate sections per interval: %d\n', n_intermediate);

    if isempty(material_indices)
        fprintf('Selected materials: all non-zero labels\n');
    else
        fprintf('Selected materials: %s\n', ...
            mat2str(material_indices));
    end

    fprintf('Total output images: %d\n', img_ct);
    fprintf('First output: %s\n', first_file);
    fprintf('Last output: %s\n', last_file);

end


function mask = preprocess_slice(slice_number, input_dir, ...
    input_prefix, crop_rectangle, material_indices)
% Load, select material labels and optionally crop an individual section.
%
% material_indices:
%   []       - Include all non-zero labels.
%   1        - Include material label 1 only.
%   [1 2]    - Include material labels 1 and 2.
%
% The returned mask is logical, with selected materials as foreground.

    filename = fullfile(input_dir, ...
        sprintf('%s%04d.png', input_prefix, slice_number));

    if ~isfile(filename)
        error('Input image not found: %s', filename);
    end

    im = imread(filename);

    % Use the red channel for RGB images.
    if ndims(im) == 3
        im = im(:,:,1);
    end

    % Select the requested material labels.
    if isempty(material_indices)
        mask = im ~= 0;
    else
        mask = ismember(im, material_indices);
    end

    % Apply cropping only when a rectangle is specified.
    if ~isempty(crop_rectangle)
        mask = imcrop(mask, crop_rectangle);
    end

    if isempty(mask) || ~any(mask(:))
        error('No selected material pixels found in section %d.', ...
            slice_number);
    end

    mask = logical(mask);

end


function interpolated = interp_shape(bottom, top, n_intermediate)
% Interpolate binary masks using their signed Euclidean distance fields.
%
% Positive signed-distance values are inside the foreground;
% negative values are outside.

    bottom = logical(bottom);
    top = logical(top);

    if ~isequal(size(bottom), size(top))
        error('Input masks must have matching dimensions.');
    end

    if n_intermediate == 0
        interpolated = false([size(bottom), 0]);
        return;
    end

    sdf_bottom = signed_distance_field(bottom);
    sdf_top = signed_distance_field(top);

    interpolated = false([size(bottom), n_intermediate]);

    % Linear interpolation between the two signed distance fields.
    alpha_values = (1:n_intermediate) / (n_intermediate + 1);

    for k = 1:n_intermediate

        alpha = alpha_values(k);

        sdf = (1 - alpha) .* sdf_bottom + alpha .* sdf_top;

        % Recover the binary mask from the interpolated zero level set.
        interpolated(:,:,k) = sdf >= 0;

    end

end


function sdf = signed_distance_field(mask)
% Calculate the Euclidean signed distance field.
% Positive inside the foreground; negative outside.

    mask = logical(mask);

    if ~any(mask(:)) || all(mask(:))
        error('Mask must contain both foreground and background pixels.');
    end

    sdf = bwdist(~mask) - bwdist(mask);

end


function write_slice(mask, output_dir, output_prefix, image_number)
% Write a binary mask as an 8-bit PNG image.

    filename = fullfile(output_dir, ...
        sprintf('%s%05d.png', output_prefix, image_number));

    imwrite(uint8(logical(mask)) * 255, filename);

end


function close_waitbar(h)
% Close the progress indicator if it is still open.

    if isvalid(h)
        close(h);
    end

end
