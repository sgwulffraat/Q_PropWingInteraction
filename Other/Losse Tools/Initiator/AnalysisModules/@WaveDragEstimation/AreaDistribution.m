function [Xi_array,area]=AreaDistribution(surface_array,x_sections,orientation)
% Separates each profile, deletes repeated data, reintegreates new
%
% Deletes repeated coordinates in each section of the profile and transform
% the array of profiles into cells of profiles
surface_array_cell=arrayfun(@(i) unique(surface_array(:,:,i),'rows','stable'),1:size(surface_array,3),'UniformOutput',false);

% Obtains the interpolation at X1i of the first and last profiles of the
% array (i.e. wing tip, wing root sections)
X1i=x_sections';
switch orientation
    case 1  % X-Axis
        extra=0;
        X2i_start=[];
        X3i_start=[];
        X2i_end=[];
        X3i_end=[];
    case 2 % Y-Axis

        surface_array=permute(surface_array,[3 2 1]);
        try
            [X2i_start,X3i_start]=interceptionXnonmonotoniccell(surface_array(:,:,1),X1i);
        catch
            [X2i_start,X3i_start]=interceptionXnonmonotoniccell_separated(surface_array(:,:,1),X1i);
        end
        try
            [X2i_end,X3i_end]=interceptionXnonmonotoniccell(surface_array(:,:,end),X1i);
        catch
            [X2i_end,X3i_end]=interceptionXnonmonotoniccell_separated(surface_array(:,:,end),X1i);
        end
        extra=size(X2i_start,2)+size(X2i_end,2);
    case 3 % Z-Axis
        extra=0;
        X2i_start=[];
        X3i_start=[];
        X2i_end=[];
        X3i_end=[];     
end

% Obtains the interpolation at X1i for each section. Sections do not need
% to be increasingly monotonic
[X2i,X3i]=cellfun(@(a) interceptionXnonmonotoniccell_separated(a,X1i),...
    surface_array_cell,...
    'UniformOutput',false);

X2i=cell2mat(X2i);
X3i=cell2mat(X3i);
X1i=repmat(X1i,1,size(X2i,2)+extra);
Xi_array=cat(3,X1i,[X2i_start, X2i, X2i_end],[X3i_start, X3i, X3i_end]);
Xi_array=permute(Xi_array,[2 3 1]); %<= cloud of points in planes X1i, with boundaries

area=arrayfun(@(a) polyarea_nan(Xi_array(:,2,a),Xi_array(:,3,a)),1:size(Xi_array,3));
end

function [X2i,X3i]=interceptionXnonmonotoniccell(profile,X1i)
% interceptionXnonmonotoniccell(profile,X1i) returns the values X2i, X3i of a 3D profile =(X1,X2,X3)
% in a plane perpendicular to X1-axis at the point X1i (column vector).
% The data must be X1 increasing and monotonic
X1=profile(:,1);
X2=profile(:,2);
X3=profile(:,3);
if and(isequal(X1,unique(X1)),issorted(X1))
    % obtain X2i and X3i
    X2i=interp1(X1,X2,X1i);
    X3i=interp1(X1,X3,X1i);
elseif and(~isequal(min(X1),X1(1)),~isequal(min(X1),X1(end)))
    [~,i_X1min]=min(X1);
    %interpolate curve a (from i=1 : i=i_X1min)
    X2ia=interp1(X1(1:i_X1min),X2(1:i_X1min),X1i);
    X3ia=interp1(X1(1:i_X1min),X3(1:i_X1min),X1i);
    %interpaolate curve b (from i=i_X1min : end)
    if X1(i_X1min)==X1(i_X1min+1) % if the next coordinate has same x bit different y and z, it takes the next point
        X2ib=interp1(X1(i_X1min+1:end),X2(i_X1min+1:end),X1i);
        X3ib=interp1(X1(i_X1min+1:end),X3(i_X1min+1:end),X1i);
    else
        X2ib=interp1(X1(i_X1min:end),X2(i_X1min:end),X1i);
        X3ib=interp1(X1(i_X1min:end),X3(i_X1min:end),X1i);
    end
    X2i=[X2ia,X2ib];
    X3i=[X3ia,X3ib];
end
end

function [X2i,X3i]=interceptionXnonmonotoniccell_separated(profile,X1i)
% interceptionXnonmonotoniccell(profile,X1i) returns the values X2i, X3i of a 3D profile =(X1,X2,X3)
% in a plane perpendicular to X1-axis at the point X1i (column vector).
% The data does not have be X1 increasing nor monotonic

% Separates the profile curve into sections according to increasing, stable
% or decrasing X1 coordinates
X1=profile(:,1);
profile_sep1=mat2cell(profile,[1, diff(find(abs(sign([1; diff(sign(diff(X1))); 1]))))']',3);
profile_sep=arrayfun(@(i) [profile_sep1{i-1}(end,:);profile_sep1{i}],2:size(profile_sep1,1),'UniformOutput',false);

% Calculates the interpolation for each segment
[X2i,X3i]=cellfun(@(a) interceptionXnonmonotoniccell_segments(a,X1i),...
    profile_sep,...
    'UniformOutput',false);
% X2i=X2i;
% X3i=X3i;
X2i=cell2mat(X2i);
X3i=cell2mat(X3i);
end

function [X2i,X3i]=interceptionXnonmonotoniccell_segments(segment,X1i)
% interceptionXnonmonotoniccell_segment(profile,X1i) returns the values
% X2i, X3i of a 3D profile =(X1,X2,X3) in a plane perpendicular to X1-axis
% at the point X1i (column vector). The data must be X1 increasing and
% monotonic

X1=segment(:,1);
X2=segment(:,2);
X3=segment(:,3);
i_method='linear';
if X1(1)==X1(end)
    % Obtains X2i and X3i if X1 is a line perpenducular to x
    X2i=NaN(size(X1i,1),1);
    X3i=NaN(size(X1i,1),1);
    
elseif  all(diff(X1) > 0); % issorted(X1)
    % Obtains X2i and X3i for ascend X1
    X2i=interp1(X1,X2,X1i,i_method,NaN);
    X3i=interp1(X1,X3,X1i,i_method,NaN);
    
    
    
    
elseif  all(diff(X1) < 0); % issorted(flip(X1,1))
    % Obtains X2i and X3i for descend X1
    X2i=interp1(X1,X2,X1i,i_method,NaN);
    X3i=interp1(X1,X3,X1i,i_method,NaN);
    
    
    
end
end

function area=polyarea_nan(X1,X2)
%Deletes NaN values and returns the area of an specific column vector
X1=X1(isnan(X1)==0);
X2=X2(isnan(X2)==0);

cc=abs(diff(X2)./diff(X1));      % Check collinearity

if size(unique([X1, X2],'rows'),1)>=3 && ~isequal(cc,ones(size(cc,1),size(cc,2))*max(cc))
    area=polyarea(X1(convhull(X1,X2)),X2(convhull(X1,X2)));
else
    area=0;
end
end


