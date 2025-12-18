%% Function to analyze failure of stringer members under tension
% In this function the different members of a blade or channel stringer 
% under tension are analyzed to check whether they will fail or not. The 
% failure mechanism that is checked is strength.

% input
% type: type of stringer ('T' or 'C')
% b: widths of the stringer members (from bottom to top)
% layup1: lay-up of the (lower) flange
% layup2: lay-up of the web
% layup3: lay-up of the upper flange (for the channel stringer only)
% mat: material properties
% Ftot: total load on the stringer (should be positive!)
% strengths: strength values of the ply
% fKD: vector with knockdown factors

% output
% c: vector with inequality constraint values
% ceq: vector with equality constraint values (not used)

function [c ceq] = ...
      analyzeStringerTens_v2(type,b,layup1,layup2,layup3,mat,Ftot,...
                                                             NxUltTen)

% Get stringer properties
[~, ~, ~, ~, ~, ~, ~, ~, ~, F] = ...
             Stringers.getStringerProps(type,b,layup1,layup2,layup3,mat,Ftot);

% Set different knockdown factors
% fETW = fKD(1);  % worst environment
% fBVID= fKD(2);  % impact damage
% fMAT = fKD(3);  % material scatter
% f_str = fETW*fBVID*fMAT; % knockdown factor for strength analysis

% Determine Nx for each member
Nx = F./b;

% Determine ply strengths with knockdown factors
% strengths_kdf = strengths.*f_str;

% Analysis for blade stringer
if strcmp(type,'T')
    % Determine tensile strength of the members
%     NxUltTen(1) = Stringers.getTensileStrength(ABD1(1:3,1:3),Q1,strengths_kdf,layup1);
%     NxUltTen(2) = Stringers.getTensileStrength(ABD2(1:3,1:3),Q2,strengths_kdf,layup2);
    % Compute constraint value
    constTenStr = Nx./NxUltTen;
% Analysis for channel stringer
elseif strcmp(type,'C')
    % Determine tensile strength of the members
%     NxUltTen(1) = Stringers.getTensileStrength(ABD1(1:3,1:3),Q1,strengths_kdf,layup1);
%     NxUltTen(2) = Stringers.getTensileStrength(ABD2(1:3,1:3),Q2,strengths_kdf,layup2);
%     NxUltTen(3) = Stringers.getTensileStrength(ABD3(1:3,1:3),Q3,strengths_kdf,layup3);
    % Compute constraint value
    constTenStr = Nx./NxUltTen;
end

c = constTenStr-1;
ceq = [];

end