%% Function to define a stacking sequence
% This function determines the complete layup if a short notation of the
% stacking sequence is given as input.

% input
% angles: vector with the unique angles of the laminate
% midplyangle: value for a possible midply angle (if no midply angle is
%              needed then make it NaN)
% str1: string to write if the laminate is balanced or not (input as:
%       'b' for balanced or 'u' for unbalanced)
% str2: string to write if the laminate is symmetric, antisymmetric or
%       simply the total laminate is given (input as: 's', 'as' or 't')

% output
% layup: a vector with the complete stacking sequence of the laminate


function [layup] = getLayup(angles,midplyangle,str1,str2)

j = 1;

for i=1:length(angles)
    layup(j) = angles(i);
    j = j+1;
    
    if strcmp(str1,'b') && rem(angles(i),90)~=0
        layup(j) = -angles(i);
        j = j+1;
    end
end

if strcmp(str2,'s')
    layup = [layup fliplr(layup)];
elseif strcmp(str2,'as')
    layup = [layup -fliplr(layup)];
end

if ~isnan(midplyangle) && ~strcmp(str2,'t')
    layup = [layup(1:end/2) midplyangle layup(end/2+1:end)];
end

if ~isnan(midplyangle) && strcmp(str2,'t')
    disp('Warning!')
    disp('If total laminate is given, then the midply angle is ignored.')
    disp('Set midply angle to NaN to get rid of this warning.')
end
    
end