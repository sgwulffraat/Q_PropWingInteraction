%% Function to determine the constraint values for a dually loaded stringer
% In this function the inequality constraint values for the stringer under
% a dual load are determined.

% input
% shape: shape of the stringer
% join_method: joining method used
% b: member widhts
% L: length of the stringer
% layup1: layup of lower flange
% layup2: layup of web
% layup3: layup of upper flange
% mat: vector with material properties
% Ftot: loads on the stringer
% strengths: vector with material strengths
% fKD: vector with knockdown factors
% cbuck_col: column buckling coefficient
% cbuck_ir: inter-rivet buckling coefficient
% min_s_riv: minimum rivet spacing for fastened stringers

% output
% c: vector with inequality constraint values
% ceq: vector with equality constraint values (unused)

function [c ceq] = analyzeStringerDual(shape,join_method,b,L,...
                                       layup1,layup2,layup3,mat,Ftot,...
                                       cbuck_col,cbuck_ir,...
                                       min_s_riv,NxUltTen,NxUltCom)

% Perform constraint analysis for tensile loading
constTenStr = ...  % strength constraint values of each member
  Stringers.analyzeStringerTens_v2(shape,b,layup1,layup2,layup3,mat,Ftot(1),...
                                                            NxUltTen);

% Perform constraint analysis for compressive loading
constComStr = Stringers.analyzeStringerComp(shape,join_method,b,L,layup1,layup2,...
                                  layup3,mat,Ftot(2),...
                                  cbuck_col,cbuck_ir,min_s_riv,NxUltCom);

c = [constTenStr constComStr];
ceq = [];
                                         
end