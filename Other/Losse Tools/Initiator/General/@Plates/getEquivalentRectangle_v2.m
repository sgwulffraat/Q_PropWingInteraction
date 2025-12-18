%% Function to determine the equivalent rectangular plate
% In this function the equivalent rectangular plate is determined from the
% four corner points that are given for the plate in the fuselage frame.
% The most important idea used in this function is that the smallest
% rectangle (in terms of area) around a convex polygon will always have one
% side collinear with the original polygon.

% input
% plate.corner_x: the x-coordinates of the plate
% plate.corner_y: the y-coordinates of the plate
% B_fig: boolean on whether figures should be made

% output
% plate.a: width in x-direction of the equivalent plate
% plate.b: width in y-direction of the equivalent plate
% plate.area_eq: area of the equivalent plate
% plate.aob: aspect ratio of the equivalen plate
% plate.corner_x_eq: the x-coordinates of the equivalent plate
% plate.corner_y_eq: the y-coordinates of the equivalent plate
% plate.th_eq: the rotation angle of the equivalent plate
% plate.area: the area of the original plate

% version monitoring
% v2: slight adjustment for fuselage frame trade studies (reverse direction
% of points (lines 35-39) and adjust slope comparison (lines 74-75))

function [plate] = getEquivalentRectangle_v2(plate,B_fig)

% Get initial points of polygon
P1in = [plate.corner_x(1,1); plate.corner_y(1,1)];
P2in = [plate.corner_x(1,2); plate.corner_y(1,2)];
P3in = [plate.corner_x(2,2); plate.corner_y(2,2)];              
P4in = [plate.corner_x(2,1); plate.corner_y(2,1)];  

% Set points in clockwise direction
P1 = P2in;
P2 = P1in;
P3 = P4in;
P4 = P3in;

% Matrix with points in clock-wise direction (with first point added at the
% end for computation purposes in Ps5)
Ps4 = [P1 P2 P3 P4];
Ps5 = [P1 P2 P3 P4 P1];

% Calculate the slopes and perpendicular slopes for each vertex of the
% polygon
slopes1 = (Ps5(2,2:end)-Ps5(2,1:end-1))./(Ps5(1,2:end)-Ps5(1,1:end-1));
slopes2 = -1./slopes1;

% Set area of the rectangle to infinite for later purposes
area_old = inf;

% For-loop to analyze each possible rectangle having one of the sides of
% the polygon collinear
for i=1:4
    
    % If figures have to be made then draw the original polygon in blue
    if B_fig == 1
        subfigure(2,2,i)
        hold on
        line([P1(1) P2(1)],[P1(2) P2(2)],'Color','b')
        line([P2(1) P3(1)],[P2(2) P3(2)],'Color','b')
        line([P3(1) P4(1)],[P3(2) P4(2)],'Color','b')
        line([P4(1) P1(1)],[P4(2) P1(2)],'Color','b')
    end
    
    % Get slope of the collinear side
    slope1 = slopes1(i);
    slope2 = slopes2(i);
    
    % Calculate the corner points of the rectangle if side is exactly 
    % horizontal or vertical
    if isinf(slope1) || isinf(slope2) || abs(slope1) < 1e-12 || ...
                                                        abs(slope2) < 1e-12
        P1r(1,1) = min(Ps4(1,:));
        P1r(2,1) = max(Ps4(2,:));
        P2r(1,1) = max(Ps4(1,:));
        P2r(2,1) = max(Ps4(2,:));
        P3r(1,1) = max(Ps4(1,:));
        P3r(2,1) = min(Ps4(2,:));
        P4r(1,1) = min(Ps4(1,:));
        P4r(2,1) = min(Ps4(2,:));
    % Calculate the corner points of the rectangle for a slope collinear
    % side
    else
        as = Ps4(2,:)-slope1.*Ps4(1,:);
        a1 = max(as);
        a2 = min(as);
        bs = Ps4(2,:)-slope2.*Ps4(1,:);
        b1 = max(bs);
        b2 = min(bs);
        P1r(1,1) = (b1-a1)/(slope1-slope2);
        P1r(2,1) = slope1*P1r(1)+a1;
        P2r(1,1) = (b2-a1)/(slope1-slope2);
        P2r(2,1) = slope1*P2r(1)+a1;
        P3r(1,1) = (b2-a2)/(slope1-slope2);
        P3r(2,1) = slope1*P3r(1)+a2;
        P4r(1,1) = (b1-a2)/(slope1-slope2);
        P4r(2,1) = slope1*P4r(1)+a2;
    end
    
    % Draw lines of found rectangle in figure
    if B_fig == 1
        line([P1r(1) P2r(1)],[P1r(2) P2r(2)],'Color','r')
        line([P2r(1) P3r(1)],[P2r(2) P3r(2)],'Color','r')
        line([P3r(1) P4r(1)],[P3r(2) P4r(2)],'Color','r')
        line([P4r(1) P1r(1)],[P4r(2) P1r(2)],'Color','r')
        axis equal
        title('Polygon and associated rectangle with one collinear side')
        xlabel('x')
        ylabel('y')
    end
    
    % Get width and height of the rectangle according to conventions in the
    % frame. The width is in the direction of the 0-degree plies and the 
    % height is in the direction of the 90-degree plies.
    slope1r = (P2r(2,1)-P1r(2,1))/(P2r(1,1)-P1r(1,1));
    if i == 1 || i == 3
        if isinf(slope1) && isinf(slope1r)
            w = sqrt(sum((P1r-P2r).^2));
            h = sqrt(sum((P2r-P3r).^2));
        elseif logical(slope1) == logical(slope1r)
            w = sqrt(sum((P1r-P2r).^2));
            h = sqrt(sum((P2r-P3r).^2));  
        else
            w = sqrt(sum((P2r-P3r).^2));
            h = sqrt(sum((P1r-P2r).^2));
        end
    else
        if isinf(slope1) && isinf(slope1r)
            w = sqrt(sum((P2r-P3r).^2));
            h = sqrt(sum((P1r-P2r).^2));
        elseif logical(slope1) == logical(slope1r)
            w = sqrt(sum((P2r-P3r).^2));
            h = sqrt(sum((P1r-P2r).^2)); 
        else
            w = sqrt(sum((P1r-P2r).^2));
            h = sqrt(sum((P2r-P3r).^2));
        end        
    end
    
    % Also determine the counterclockwise rotation angle of the plate 
    % w.r.t. the horizontal.
    % Set the points according to the edge of the cylinder that has been
    % considered
    if i == 1
        xs = [P1(1,1) P2(1,1)];
        ys = [P1(2,1) P2(2,1)];
    elseif i == 2
        xs = [P3(1,1) P2(1,1)];
        ys = [P3(2,1) P2(2,1)];        
    elseif i == 3
        xs = [P4(1,1) P3(1,1)];
        ys = [P4(2,1) P3(2,1)];  
     elseif i == 4
        xs = [P4(1,1) P1(1,1)];
        ys = [P4(2,1) P1(2,1)];  
    end
    
    % Compute the angle between two clockwise points from the original
    % convex shape
    if xs(2) > xs(1) && ys(2) > ys(1)
        th = atan((ys(2)-ys(1))./(xs(2)-xs(1)));
    elseif xs(2) < xs(1) && ys(2) > ys(1)
        th = pi - atan(abs(ys(2)-ys(1))./abs(xs(2)-xs(1)));
    elseif xs(2) < xs(1) && ys(2) < ys(1)
        th = pi + atan(abs(ys(2)-ys(1))./abs(xs(2)-xs(1)));
    elseif xs(2) > xs(1) && ys(2) < ys(1)
        th = 2*pi - atan(abs(ys(2)-ys(1))./abs(xs(2)-xs(1)));
    elseif ys(2) == ys(1) && xs(2) > xs(1)
        th = 0;
    elseif ys(2) == ys(1) && xs(2) < xs(1)
        th = pi;
    elseif ys(2) > ys(1) && xs(2) == xs(1)
        th = pi/2;
    elseif ys(2) < ys(1) && xs(2) == xs(1)
        th = 3*pi/2;
    end
    
    % For the second and fourth slope the angle has to be adjusted
    if i == 2 || i == 4
        th = th - pi/2;
    end
    
    % Compute area of found rectangle
    area_new = w*h;
    
    % Store data if the rectangle has a smaller area than any of the
    % rectangles previously found
    if area_new < area_old
        area_opt = area_new;
        area_old = area_new;
        w_opt = w;
        h_opt = h;
        Px_eq = [P1r(1) P2r(1) P3r(1) P4r(1)];
        Py_eq = [P1r(2) P2r(2) P3r(2) P4r(2)];
        th_opt = th;
    end
end

% Store equivalent rectangle in the plate structure
plate.a = w_opt;
plate.b = h_opt;
plate.area_eq = area_opt;
plate.aob = w_opt/h_opt;
plate.corner_x_eq = Px_eq;
plate.corner_y_eq = Py_eq;
plate.th_eq = th_opt;

% Compute the actual area of the rectangle
corner_xv = [plate.corner_x(1,1:2) plate.corner_x(2,1:2)];
corner_yv = [plate.corner_y(1,1:2) plate.corner_y(2,1:2)];
vconv = convhull(corner_xv,corner_yv);
plate.area = polyarea(corner_xv(vconv),corner_yv(vconv));

end