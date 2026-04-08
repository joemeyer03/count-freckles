function count_freckles( collect_flag, im_in )

    %% Read in image and args
    if ( nargin < 2 )
        warning('using the default filename ...\n');
        im_in = '/MATLAB Drive/022326_hand_less_wrist.JPG';
    end
    if ( nargin < 1 )
        warning('using saved datapoints ...\n');
        collect_flag = "";
    end
    
    im = im2double(imread( im_in ));
    % Shrink image to manageable size
    im = imresize(im,[NaN, 1024]);

    %% Preprocess image
    im_cleaned = clean_image( im );
    
    %% Collect data points
    if collect_flag == "-c"
        [freckles, hand] = collect_samples (im_cleaned);
    else
        load('saved_points.mat');
    end
    
    %% Seperate freckles from hand
    bw = mahal_classifier (im_cleaned, freckles, hand, im_in);

    %% Count the freckles
    [bw, freckle_count] = morphology_and_count (bw);

    %% Display the results
    display_results (bw, im, freckle_count, im_in);

end

function [cleaned] = clean_image ( im )

    %% Remove background
    % Increase contrast and use otsu's method to find threshold
    % and remove the background
    imgray = rgb2gray(im);
    imgray = imgray.^(0.1);
    threshold = graythresh(imgray);
    mask = ~imbinarize(imgray, threshold);
    % Keep only largest object
    mask = bwareafilt(mask, 1);
    % Add line to bottom so fill holes works correctly
    mask(end, :) = 1;
    mask = imfill(mask, 'holes');
    % Remove edges to get rid of areas close to background
    se = strel('disk',8);  
    mask = imerode(mask, se);
    % Apply mask to original image
    im(repmat(~mask, [1 1 3])) = 0;

    figure('Position', [10 10 1200 900] );
    imagesc( im );
    colormap( jet(256) );
    axis image;
    title("Background Removed");

    % Inrease contrast between freckles and hand
    im_eq = zeros(size(im));
    for c = 1:3
        im_eq(:,:,c) = adapthisteq(im(:,:,c));
    end

    cleaned = im_eq;

end

function [freckles, hand] = collect_samples ( im )

    % Show contrasted image so freckles are easier to find
    figure('Position', [10 10 1200 900] );
    imagesc( im );
    colormap( jet(256) );
    axis image;
    title("Click on freckles, hit enter, click on hand, hit enter");

    % Collect freckle pixels
    disp('Click on several FRECKLES, then press Enter');
    [xf, yf] = getpts;
    freckles = [xf, yf];

    % If entered none, load in from saved_points
    if isempty(xf)
        
        % read from file to fill in data for all
        load('saved_points.mat');

    else

        % Collect hand pixels
        disp('Click on several HAND pixels, then press Enter');
        [xh, yh] = getpts;
        hand = [xh, yh];

        % Save points
        save('saved_points.mat', 'freckles', 'hand');

    end

end

function bw = mahal_classifier (im, freckles, hand, file)

    % Convert to cielab for more accurate distances
    im = rgb2lab(im);
    
    % Get the pixel colors for freckles
    freckle_colors = zeros(length(freckles), 3);
    for i = 1:length(freckles)
        freckle_colors(i,:) = im(round(freckles(i,2)), round(freckles(i,1)), :);
    end
    
    % Get the pixel colors for hand
    hand_colors = zeros(length(hand), 3);
    for i = 1:length(hand)
        hand_colors(i,:) = im(round(hand(i,2)), round(hand(i,1)), :);
    end
    
    % Resize image
    [m, n, ~] = size(im);
    X = reshape(im, [], 3);

    %% Calculate mahalanobis
    % Calculate covariance and means
    freckle_cov = cov(freckle_colors);
    hand_cov = cov(hand_colors);
    freckle_mean = mean(freckle_colors);
    hand_mean = mean(hand_colors);
    
    inv_f = inv(freckle_cov);
    inv_h = inv(hand_cov);
    
    % Classify pixels based on distance between freckle and hand
    D_freckle = sum((X - freckle_mean) * inv_f .* (X - freckle_mean), 2);
    D_hand = sum((X - hand_mean) * inv_h .* (X - hand_mean), 2);

    % Provide some bias towards hand pixels to remove false freckles
    D_freckle = D_freckle - 2*log(0.1);  
    D_hand = D_hand - 2*log(0.9);  

    % Create a class map assign each pixel's class
    class_map = zeros(size(D_freckle));
    
    % Set pixels in freckle to 1 and hand to 2
    class_map(D_freckle <= D_hand) = 1;
    class_map(D_hand < D_freckle) = 2;
    
    % Reshape into original proportions
    class_img = reshape(class_map, m, n);
    
    % Create binary image using class image 
    bw = class_img == 1;
    
    % Create color map
    color_map = [0 1 0;  % freckle color (g)
                0 0 1];  % hand color (b)

    % Scatter plot of pixels for testing
    figure('Position', [10 10 1200 900] );
    % Plot provided freckle colors
    scatter3(freckle_colors(:,1),freckle_colors(:,2),freckle_colors(:,3),100,'o', 'filled','MarkerFaceColor','g')
    hold on
    % Plot provided hand colors
    scatter3(hand_colors(:,1),hand_colors(:,2),hand_colors(:,3),100,'o', 'filled', 'MarkerFaceColor','b')
    hold on
    xlabel('L*');
    ylabel('a*');
    zlabel('b*');
    legend('Freckle','Hand','Location','best');
    title('Pixels Classified by Freckle and Hand');
    pause();
    % Plot all other pixels colored by their class
    scatter3(X(:,1),X(:,2),X(:,3),10,color_map(class_map,:),'.')
    pause();
    file_name = split(file, ".");
    save_curr_fig_to_file(file_name(1) + "_scatter." + file_name(2));
    hold off

    % Display the first classified binary image
    figure('Position', [10 10 1200 900] );
    imagesc( bw );
    colormap( gray(256) );
    axis image;
    title('Classified (not cleaned)');

end


function [bw, count] = morphology_and_count (bw)

    % Remove noise
    bw = bwareaopen(bw, 3); 
    bw = imopen(bw, strel('disk',4));
    
    % Display the cleaned classified binary image
    figure('Position', [10 10 1200 900] );
    imagesc( bw );
    colormap( gray(256) );
    axis image;
    title('Classified (cleaned)');
    
    % Count connected objects
    cc = bwconncomp(bw);
    count = cc.NumObjects;

end

function display_results (bw, im, freckle_count, file)

    % Print results
    fprintf('Number of freckles: %d\n', freckle_count);
    
    % Find boundaries of binary image
    bounds = bwboundaries(bw);

    % Display original image with the freckle boundaries
    figure('Position', [10 10 1200 900] );
    imagesc( im );
    colormap( jet(256) );
    axis image;
    title('Number of freckles: ', freckle_count);
    hold on
    for k = 1:length(bounds)
        boundary = bounds{k};
        plot(boundary(:,2), boundary(:,1), 'b', 'LineWidth', 1);
    end

    file_name = split(file, ".");
    save_curr_fig_to_file(file_name(1) + "_freckles_" + freckle_count + "." + file_name(2));
    
    hold off

end

function save_curr_fig_to_file (fn_out)
    fr = getframe( gcf );
    
    %  Save the image and colormap to the given PNG filename.
    imwrite( fr.cdata, fn_out, 'PNG' );
end