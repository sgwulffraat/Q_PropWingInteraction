%% Function to analyze failure of stringer members under compression
% In this function the different members of a blade or channel stringer 
% under compression are analyzed to check whether they will fail or not. 
% The failure mechanisms that are checked are: strength, crippling and 
% column buckling.

% input
% type: type of stringer ('T' or 'C')
% join_method: method of joining of the stringer ('bonding'/
%                                                  'co-curing'/'fastening')
% b: widths of the stringer members (from bottom to top)
% L: length of the stringer for buckling calculations
% layup1: lay-up of the (lower) flange
% layup2: lay-up of the web
% layup3: lay-up of the upper flange (for the channel stringer only)
% mat: material properties
% Ftot: total load on the stringer (should be negative!)
% strengths: strength values of the ply
% fKD: vector with knockdown factors
% cbuck_col: buckling coefficient for column buckling analysis
% cbuck_ir: buckling coefficient for inter-rivet buckling
% min_s_riv: minimum value for the rivet spacing

% output
% c: inequality constraint values needed for optimization
% ceq: equality constraint values needed for optimization (not used)

function [c, ceq] = ...
      analyzeStringerComp(type,join_method,b,L,layup1,layup2,layup3,mat,...
                     Ftot,cbuck_col,cbuck_ir,min_s_riv,NxUltCom)

% Get stringer properties
[ABD1, ~, ~, ~, ~, ~, ~, ~, ~, F, EI, t] = ...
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
    % Determine compressive strength of laminates
%     NxUltCom(1) = Stringers.getCompressiveStrength(ABD1(1:3,1:3),Q1,...
%                                                      strengths_kdf,layup1);
%     NxUltCom(2) = Stringers.getCompressiveStrength(ABD2(1:3,1:3),Q2,...
%                                                      strengths_kdf,layup2);
    % Determine critical crippling load
    NxCrip(1)= Stringers.OEFcrippling(b(1)/2,t(1))*NxUltCom(1);
    NxCrip(2)= Stringers.OEFcrippling(b(2),t(2))*NxUltCom(2);
    % Calculate constraint value for compressive strength and crippling
    % (note that the critical crippling load is always lower or equal to
    % the compressive strength of the laminate)
    constCripOrCompStr = Nx./NxCrip;
    % Determine constraint value for column buckling
    constBuck = abs(Ftot)/(cbuck_col*pi^2*EI/L^2);
% Analysis for channel stringer    
elseif strcmp(type,'C')
    % Determine compressive strength of laminates
%     NxUltCom(1) = Stringers.getCompressiveStrength(ABD1(1:3,1:3),Q1,...
%                                                      strengths_kdf,layup1);
%     NxUltCom(2) = Stringers.getCompressiveStrength(ABD2(1:3,1:3),Q2,...
%                                                      strengths_kdf,layup2);
%     NxUltCom(3) = Stringers.getCompressiveStrength(ABD3(1:3,1:3),Q3,...
%                                                      strengths_kdf,layup3);
    % Determine critical crippling load
    NxCrip(1)= Stringers.OEFcrippling(b(1),t(1))*NxUltCom(1);
    NxCrip(2)= Stringers.NEFcrippling(b(2),t(2))*NxUltCom(2);
    NxCrip(3)= Stringers.OEFcrippling(b(3),t(3))*NxUltCom(3);
    % Calculate constraint values for compressive strength and crippling
    % (note that the critical crippling load is always lower or equal to
    % the compressive strength of the laminate)      
    constCripOrCompStr = Nx./NxCrip;      
    % Determine constraint value for column buckling
    constBuck = abs(Ftot)/(cbuck_col*pi^2*EI/L^2);
end

if strcmp(join_method,'fastening')
    % Calculate required fastener spacing for crippling to be critical
    % (based on (C8.7 eq8.57))
    req_s_riv = sqrt(-cbuck_ir*pi^2*ABD1(4,4)/NxCrip(1));    
    % If the required rivet spacing is too low, then the constraint on
    % crippling/strength should be replaced by a constraint on the
    % inter-rivet buckling of the riveted lower flange.
    if req_s_riv < min_s_riv
        NxIRB = -cbuck_ir*pi^2*ABD1(4,4)/min_s_riv^2;
        constCripOrCompStr(1) = Nx(1)./NxIRB;
    end
end

% Compute constraint vectors for output
c = [constCripOrCompStr constBuck] - 1;
ceq = [];

end