% Digitized Roskam Figure 10.46 a b c 
% Aileron rolling moment parameter

function [RollMomPar] = FigRollMomPar(~,imp,aero)

% Find Beta*A/k
EqWing = imp.EqWing;                                                        % Call the equivalent wing
a = aero.Beta*EqWing.AR/aero.k_Wing ;                                        % Parameter
aref = [2;4;8];                                                             % Reference Parameter
Taper = EqWing.Tapers;                                                      % Get the overall wing taper
Taperref = [0;0.5;1] ;                                                      % Reference taper ratio
SweepQC =EqWing.SweepQC;                                                        % Get the mean sweep at quarter chord
SweepBeta = atand(tand(SweepQC/aero.Beta));                                 % Sweep beta
ReferenceSweepBeta = [0;40;-40;60] ;                                        % Reference Sweep beta

%% Part I taper = 0
% Taper = 0 , parameter = 2
Curve1(1,:) =[0 0.00313873 0.0137646 0.0333817 0.0603552 0.0963198 0.138823 0.182145 0.219744 0.255709 0.277778] ;
Curve1(2,:) =[0 0.0030025 0.014582 0.0343353 0.0622624 0.101088 0.146725 0.187594 0.227781 0.261158 0.278868];
Curve1(3,:) =[0 0.00164021 0.0125386 0.028205 0.0547698 0.0867838 0.122885 0.160348 0.193043 0.22097 0.242086];
Curve1(4,:) =[0 0.0030025 0.0132197 0.0309296 0.0595378 0.0956387 0.135145 0.173971 0.212796 0.240042 0.255709];

ParameterCurve0(1,:) = interp1(ReferenceSweepBeta,Curve1,SweepBeta,'linear','extrap') ;

% Taper = 0 , parameter = 4
Curve2(1,:) =[0 0.00608058 0.0266761 0.0619827 0.112981 0.173787 0.237535 0.299321 0.362089 0.412106 0.440548];
Curve2(2,:) =[0 0.00706132 0.0266761 0.0649249 0.116904 0.178691 0.248323 0.310109 0.374838 0.416029 0.442509];
Curve2(3,:) =[0 0.00608058 0.0237339 0.0541368 0.09827 0.144365 0.196344 0.241458 0.291475 0.330705 0.363069];
Curve2(4,:) =[0 0.00608058 0.0256953 0.0619827 0.110039 0.162999 0.219882 0.271861 0.317955 0.3513 0.36405];

ParameterCurve0(2,:) = interp1(ReferenceSweepBeta,Curve2,SweepBeta,'linear','extrap') ;
    
% Taper = 0 , parameter = 8
Curve3(1,:) =[0 0.0111975 0.0426293 0.0927236 0.165409 0.252829 0.351053 0.445348 0.526874 0.59072 0.627063] ;
Curve3(2,:) =[0 0.0111975 0.0465582 0.10451 0.188983 0.280332 0.379538 0.46794 0.540625 0.59072 0.611347];
Curve3(3,:) =[0 0.00628634 0.0308424 0.0770077 0.148711 0.211575 0.276403 0.335337 0.393289 0.447313 0.484638];
Curve3(4,:) =[0 0.0102153 0.0445937 0.100581 0.186036 0.252829 0.329444 0.38936 0.441419 0.47678 0.48562];
    
ParameterCurve0(3,:) = interp1(ReferenceSweepBeta,Curve3,SweepBeta,'linear','extrap') ;

% Interpolate for reference parameter a
InterpolatedForParameter(1,:) = interp1(aref,ParameterCurve0,a,'linear','extrap') ;

%% Part II taper = 0.5
% Taper = 0.5 parameter = 2
Curve4(1,:) =[0 0.00940835 0.025102 0.0506042 0.0810107 0.116321 0.157517 0.204598 0.248737 0.288952 0.314454] ;
Curve4(2,:) =[0 0.00875445 0.025102 0.0504407 0.0815011 0.116648 0.158335 0.202473 0.241707 0.279307 0.30628] ;
Curve4(3,:) =[0 0.00711969 0.0210151 0.0406322 0.068423 0.101118 0.142804 0.18776 0.235168 0.272768 0.295654] ;
Curve4(4,:) =[0 0.00630231 0.0242846 0.0471712 0.0741447 0.108475 0.150978 0.193482 0.235168 0.266229 0.289115] ;
    
ParameterCurve05(1,:) = interp1(ReferenceSweepBeta,Curve4,SweepBeta,'linear','extrap') ;

% Taper = 0.5 parameter = 4
Curve5(1,:) =[0 0.0107004 0.0350195 0.077821 0.123541 0.185798 0.255837 0.342412 0.423152 0.487354 0.535992] ;
Curve5(2,:) =[0 0.0116732 0.0359922 0.0758755 0.124514 0.184825 0.255837 0.337549 0.409533 0.470817 0.512646] ;
Curve5(3,:) =[0 0.00680934 0.0282101 0.0603113 0.0992218 0.150778 0.214981 0.292802 0.367704 0.429961 0.475681] ;
Curve5(4,:) =[0 0.00875486 0.0301556 0.0651751 0.11284 0.170233 0.228599 0.294747 0.348249 0.395914 0.430934] ;
     
ParameterCurve05(2,:) = interp1(ReferenceSweepBeta,Curve5,SweepBeta,'linear','extrap') ;

% Taper = 0.5 parameter = 8
Curve6(1,:) =[0 0.0147044 0.0480345 0.111754 0.185276 0.277424 0.392118 0.508774 0.618567 0.718557 0.797961] ;
Curve6(2,:) =[0 0.0137241 0.0470542 0.105872 0.176453 0.275463 0.388197 0.484266 0.575434 0.656798 0.72738] ;
Curve6(3,:) =[0 0.00882266 0.0333301 0.0745025 0.122537 0.188217 0.266641 0.372512 0.478384 0.574453 0.66072] ;
Curve6(4,:) =[0 0.0127438 0.0480345 0.0980296 0.160769 0.23135 0.306833 0.376434 0.442114 0.502892 0.552887] ;

ParameterCurve05(3,:) = interp1(ReferenceSweepBeta,Curve6,SweepBeta,'linear','extrap') ;

% Interpolate for reference parameter a
InterpolatedForParameter(2,:) = interp1(aref,ParameterCurve05,a,'linear','extrap') ;   

%% Part II taper = 1
% Taper = 1 parameter = 2
Curve7(1,:) =[0 0.00824499 0.024735 0.0471143 0.0824499 0.121319 0.163722 0.208481 0.252061 0.293286 0.319199] ;
Curve7(2,:) =[0 0.00824499 0.0223793 0.0482921 0.0777385 0.117786 0.159011 0.201217 0.246368 0.286612 0.312132] ;
Curve7(3,:) =[0 0.00687083 0.0196309 0.0422065 0.069689  0.10797 0.149195 0.194346 0.240479 0.281704 0.308206];
Curve7(4,:) =[0 0.00785238 0.021594 0.0471143 0.0765607 0.110915 0.150177 0.192383 0.230664 0.268944 0.293483] ;
      
ParameterCurve1(1,:) = interp1(ReferenceSweepBeta,Curve7,SweepBeta,'linear','extrap') ;
    
% Taper = 1 parameter = 4
Curve8(1,:) =[0 0.00883046 0.0343407 0.0716248 0.121664 0.186421 0.262951 0.349294 0.434655 0.502355 0.555338] ;
Curve8(2,:) =[0 0.00981162 0.0323783 0.0686813 0.119702 0.183477 0.257064 0.335557 0.411107 0.471939 0.520997] ;
Curve8(3,:) =[0 0.00883046 0.0294349 0.0637755 0.107928 0.158948 0.224686 0.299254 0.384615 0.44741 0.500392] ;
Curve8(4,:) =[0 0.00981162 0.0313972 0.0647567 0.110871 0.163854 0.229592 0.288462 0.34635 0.39737 0.440542] ;

ParameterCurve1(2,:) = interp1(ReferenceSweepBeta,Curve8,SweepBeta,'linear','extrap') ;
      
% Taper = 1 parameter = 8
Curve9(1,:) =[0 0.0156763 0.0470289 0.109734 0.189095 0.283153 0.393867 0.521236 0.650566 0.765199 0.847499] ;
Curve9(2,:) =[0 0.0137167 0.0489884 0.103855 0.178318 0.278254 0.391907 0.509479 0.600598 0.688777 0.762259] ;
Curve9(3,:) =[0 0.00979768 0.0372312 0.0705433 0.119532 0.191055 0.287072 0.402685 0.520257 0.626072 0.71915] ;
Curve9(4,:) =[0 0.0137167 0.0411502 0.0920982 0.154803 0.229266 0.306667 0.38015 0.449713 0.519277 0.575124] ;
      
ParameterCurve1(3,:) = interp1(ReferenceSweepBeta,Curve9,SweepBeta,'linear','extrap') ;

% Interpolate for reference parameter a
InterpolatedForParameter(3,:) = interp1(aref,ParameterCurve1,a,'linear','extrap') ;   

%% Get the RollMomPar
% Interpolate for taper
InterpolatedForTaperRatio = interp1(Taperref,InterpolatedForParameter,Taper,'linear','extrap') ;

% Interpolate for aileron (eta) 
xin = imp.Aileron.Eta_in ;
xout = imp.Aileron.Eta_out ;
xAxis = 0:0.1:1.0;
RollMomParOutboard = interp1(xAxis,InterpolatedForTaperRatio,xout,'linear','extrap') ;
RollMomParInboard = interp1(xAxis,InterpolatedForTaperRatio,xin,'linear','extrap') ;

% Get result
RollMomPar = RollMomParOutboard - RollMomParInboard ;
    
end

