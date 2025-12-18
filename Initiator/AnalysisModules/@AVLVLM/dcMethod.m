function [delta_u] = dcMethod(~, B, m, u, CAA, saturation)
delta_u_max = CAA.Setup.delta_u_max;
delta_u_min = CAA.Setup.delta_u_min;

B_effectiveness = B(2,:)./B(1,:); % get the effectiveness of each CS by dividing CD/Cm
[~, B_effect_idx] = sort(abs(B_effectiveness)); % the amount of drag per moment should be as small as possible (in absolute sense)

n = length(B(1,:)); % number of columns
delta_u = zeros(length(B(1,:)),1); % initiating the deflection vector
B_effect_idx(n+1) = n+1; % this is created as dummy, to make the last boolean in the first if-statement valid
u(n+1) = 1; % this is created as dummy, to make the last boolean in the first if-statement valid

    for i = 1:n
        p = B_effect_idx(i); % change the order here, by selecting the index that is to be deflected first
        if ~saturation(p) || i==n || u(B_effect_idx(i+1))==0 %  || all(saturation==1) 
        delta_u(p) = m(1)/B(1,(p));
        end
        delta_u = max(delta_u_min,min(delta_u,delta_u_max));% saturation function, clipping variables to min or max
        saturation(delta_u==delta_u_max|delta_u==delta_u_min) = true; % update the saturation vector, if saturated
        saturation(delta_u~=delta_u_max&delta_u~=delta_u_min) = false; % update the saturation vector, if not saturated

        if saturation(p)
           m(1) = m(1) - B(1,p)*delta_u(p); 
        elseif ~saturation(p)
            break
        end
    end
end