function [lambda] = Vector2dcm(vFirst, vSecond)
%VECTOR2DCM Calculates the direction cosines matrix from an axial vector

l1 = vFirst/norm(vFirst);
% if axial vector is on global y-axis, place first axis on -X, otherwise on Y
if nargin == 1
    if l1(1)==0 && abs(l1(2))==1 && l1(3)==0
        vSecond = [-1 0 0];
    else
        vSecond = [0 1 0];
    end
end

l3 = cross(l1,vSecond)/norm(cross(l1,vSecond));
l2 = cross(l3,l1)/norm(cross(l3,l1));
lambda = [l1;l2;l3];
end
