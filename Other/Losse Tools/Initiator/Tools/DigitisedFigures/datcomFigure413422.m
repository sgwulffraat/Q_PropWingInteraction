function [deltaCL] = datcomFigure413422(dy,sweep,mach)
%Calculates the Mach number correction for subsonic maximum lift of
%high aspect ratio wings,
%from Datcom figure 4.1.3.4-21a

Mach1 = [0.2 0.3 0.4 0.5];
Mach2 = [0.2 0.3 0.4 0.5 0.6];
Mach3 = [0.5 0.6];
Mach4 = [0.4 0.5 0.6];

CLs0y200 = [0 -0.0025 -0.0025 0];
CLs0y225 = [0 -0.13 -0.19 -0.2 -0.19];
CLs0y250 = [0 -0.20 -0.32 -0.4 -0.45];
CLs0y300 = [0 -0.22 -0.36 -0.46 -0.5];
CLs0y400 = [0 -0.25 -0.42 -0.55 -0.64];
CLs0y450 = [0 -0.25 -0.45 -0.6 -0.72];

CLs2y200 = [0 -0.04 -0.045 -0.02];
CLs2y225 = [0 -0.09 -0.16 -0.22 -0.25];
CLs2y250 = [0 -0.11 -0.19 -0.25 -0.28];
CLs2y300 = [0 -0.13 -0.225 -0.3 -0.34];
CLs2y400 = [0 -0.15 -0.26 -0.36 -0.44];
CLs2y450 = [0 -0.15 -0.28 -0.41 -0.51];

CLs4y200 = [0 -0.04 -0.07 -0.09 -0.1];
CLs4y300 = [0 -0.04 -0.09 -0.13 -0.18];
CLs4y400 = [0 -0.07 -0.12 -0.18 -0.25];
CLs4y450 = [0 -0.07 -0.13 -0.22 -0.3];

CLs6y200 = [0 -0.04 -0.08 -0.13 -0.2];
%CLs6y225 = [-0.01];
CLs6y300 = [0 -0.03];
CLs6y400 = [0 -0.3 -0.07];
CLs6y450 = [-0.02 -0.05 -0.1];

if sweep == 0
    if dy <= 2
        if mach <= 0.5
            curve200 = polyfit(Mach1,CLs0y200,2);
            deltaCL = polyval(curve200,mach);
        else
            deltaCL = 0;
        end
    elseif dy > 2 && dy <= 2.25
        if mach <= 0.5
            curve200 = polyfit(Mach1,CLs0y200,2);
            Yp01 = polyval(curve200,mach);
        else
            Yp01 = 0;
        end
        curve225 = polyfit(Mach2,CLs0y225,2);
        Yp02 = polyval(curve225,mach);
        deltaCL = interp1([2 2.25],[Yp01 Yp02],dy);
    elseif dy > 2.25 && dy <= 2.5
        curve225 = polyfit(Mach2,CLs0y225,2);
        curve250 = polyfit(Mach2,CLs0y250,2);
        Yp01 = polyval(curve225,mach);
        Yp02 = polyval(curve250,mach);
        deltaCL = interp1([2.25 2.5],[Yp01 Yp02],dy);
    elseif dy > 2.5 && dy <= 3
        curve250 = polyfit(Mach2,CLs0y250,2);
        curve300 = polyfit(Mach2,CLs0y300,2);
        Yp01 = polyval(curve250,mach);
        Yp02 = polyval(curve300,mach);
        deltaCL = interp1([2.5 3],[Yp01 Yp02],dy);
    elseif dy > 3 && dy <= 4
        curve300 = polyfit(Mach2,CLs0y300,2);
        curve400 = polyfit(Mach2,CLs0y400,2);
        Yp01 = polyval(curve300,mach);
        Yp02 = polyval(curve400,mach);
        deltaCL = interp1([3 4],[Yp01 Yp02],dy);
    elseif dy > 4 && dy <= 4.5
        curve400 = polyfit(Mach2,CLs0y400,2);
        curve450 = polyfit(Mach2,CLs0y450,2);
        Yp01 = polyval(curve400,mach);
        Yp02 = polyval(curve450,mach);
        deltaCL = interp1([4 4.5],[Yp01 Yp02],dy);
    else
        curve450 = polyfit(Mach2,CLs0y450,2);
        deltaCL = polyval(curve450,mach);
    end
elseif sweep > 0 && sweep <= 20
    if dy <= 2
        if mach <= 0.5
            curve200 = polyfit(Mach1,CLs0y200,2);
            dCL1 = polyval(curve200,mach);
        else
            dCL1 = 0;
        end
        if mach <= 0.55
            curve200 = polyfit(Mach1,CLs2y200,2);
            dCL2 = polyval(curve200,mach);
        else
            dCL2 = 0;
        end
        deltaCL = interp1([0 20],[dCL1 dCL2],sweep);
    elseif dy > 2 && dy <= 2.25
        if mach <= 0.5
            curve200 = polyfit(Mach1,CLs0y200,2);
            Yp01 = polyval(curve200,mach);
        else
            Yp01 = 0;
        end
        curve225 = polyfit(Mach2,CLs0y225,2);
        Yp02 = polyval(curve225,mach);
        dCL1 = interp1([2 2.25],[Yp01 Yp02],dy);
        if mach <= 0.55
            curve200 = polyfit(Mach1,CLs2y200,2);
            Yp01 = polyval(curve200,mach);
        else
            Yp01 = 0;
        end
        curve225 = polyfit(Mach2,CLs2y225,2);
        Yp02 = polyval(curve225,mach);
        dCL2 = interp1([2 2.25],[Yp01 Yp02],dy);
        deltaCL = interp1([0 20],[dCL1 dCL2],sweep);
    elseif dy > 2.25 && dy <= 2.5
        curve225 = polyfit(Mach2,CLs0y225,2);
        curve250 = polyfit(Mach2,CLs0y250,2);
        Yp01 = polyval(curve225,mach);
        Yp02 = polyval(curve250,mach);
        dCL1 = interp1([2.25 2.5],[Yp01 Yp02],dy);
        curve225 = polyfit(Mach2,CLs2y225,2);
        curve250 = polyfit(Mach2,CLs2y250,2);
        Yp01 = polyval(curve225,mach);
        Yp02 = polyval(curve250,mach);
        dCL2 = interp1([2.25 2.5],[Yp01 Yp02],dy);
        deltaCL = interp1([0 20],[dCL1 dCL2],sweep);
    elseif dy > 2.5 && dy <= 3
        curve250 = polyfit(Mach2,CLs0y250,2);
        curve300 = polyfit(Mach2,CLs0y300,2);
        Yp01 = polyval(curve250,mach);
        Yp02 = polyval(curve300,mach);
        dCL1 = interp1([2.5 3],[Yp01 Yp02],dy);
        curve250 = polyfit(Mach2,CLs2y250,2);
        curve300 = polyfit(Mach2,CLs2y300,2);
        Yp01 = polyval(curve250,mach);
        Yp02 = polyval(curve300,mach);
        dCL2 = interp1([2.5 3],[Yp01 Yp02],dy);
        deltaCL = interp1([0 20],[dCL1 dCL2],sweep);
    elseif dy > 3 && dy <= 4
        curve300 = polyfit(Mach2,CLs0y300,2);
        curve400 = polyfit(Mach2,CLs0y400,2);
        Yp01 = polyval(curve300,mach);
        Yp02 = polyval(curve400,mach);
        dCL1 = interp1([3 4],[Yp01 Yp02],dy);
        curve300 = polyfit(Mach2,CLs2y300,2);
        curve400 = polyfit(Mach2,CLs2y400,2);
        Yp01 = polyval(curve300,mach);
        Yp02 = polyval(curve400,mach);
        dCL2 = interp1([3 4],[Yp01 Yp02],dy);
        deltaCL = interp1([0 20],[dCL1 dCL2],sweep);
    elseif dy > 4 && dy <= 4.5
        curve400 = polyfit(Mach2,CLs0y400,2);
        curve450 = polyfit(Mach2,CLs0y450,2);
        Yp01 = polyval(curve400,mach);
        Yp02 = polyval(curve450,mach);
        dCL1 = interp1([4 4.5],[Yp01 Yp02],dy);
        curve400 = polyfit(Mach2,CLs2y400,2);
        curve450 = polyfit(Mach2,CLs2y450,2);
        Yp01 = polyval(curve400,mach);
        Yp02 = polyval(curve450,mach);
        dCL2 = interp1([4 4.5],[Yp01 Yp02],dy);
        deltaCL = interp1([0 20],[dCL1 dCL2],sweep);
    else
        curve450 = polyfit(Mach2,CLs0y450,2);
        dCL1 = polyval(curve450,mach);
        curve450 = polyfit(Mach2,CLs2y450,2);
        dCL2 = polyval(curve450,mach);
        deltaCL = interp1([0 20],[dCL1 dCL2],sweep);
    end
elseif sweep > 20 && sweep <= 40
    if dy <= 2
        if mach <= 0.55
            curve200 = polyfit(Mach1,CLs2y200,2);
            dCL2 = polyval(curve200,mach);
        else
            dCL2 = 0;
        end
        curve200 = polyfit(Mach2,CLs4y200,2);
        dCL1 = polyval(curve200,mach);
        deltaCL = interp1([20 40],[dCL2 dCL1],sweep);
    elseif dy > 2 && dy <= 2.25
        if mach <= 0.55
            curve200 = polyfit(Mach1,CLs2y200,2);
            Yp01 = polyval(curve200,mach);
        else
            Yp01 = 0;
        end
        curve225 = polyfit(Mach2,CLs2y225,2);
        Yp02 = polyval(curve225,mach);
        dCL2 = interp1([2 2.25],[Yp01 Yp02],dy);
        curve200 = polyfit(Mach2,CLs4y200,2);
        curve300 = polyfit(Mach2,CLs4y300,2);
        Yp01 = polyval(curve200,mach);
        Yp02 = polyval(curve300,mach);
        dCL1 = interp1([2 3],[Yp01 Yp02],dy);
        deltaCL = interp1([20 40],[dCL2 dCL1],sweep);
    elseif dy > 2.25 && dy <= 2.5
        curve225 = polyfit(Mach2,CLs2y225,2);
        curve250 = polyfit(Mach2,CLs2y250,2);
        Yp01 = polyval(curve225,mach);
        Yp02 = polyval(curve250,mach);
        dCL2 = interp1([2.25 2.5],[Yp01 Yp02],dy);
        curve200 = polyfit(Mach2,CLs4y200,2);
        curve300 = polyfit(Mach2,CLs4y300,2);
        Yp01 = polyval(curve200,mach);
        Yp02 = polyval(curve300,mach);
        dCL1 = interp1([2 3],[Yp01 Yp02],dy);
        deltaCL = interp1([20 40],[dCL2 dCL1],sweep);
    elseif dy > 2.5 && dy <= 3
        curve250 = polyfit(Mach2,CLs2y250,2);
        curve300 = polyfit(Mach2,CLs2y300,2);
        Yp01 = polyval(curve250,mach);
        Yp02 = polyval(curve300,mach);
        dCL2 = interp1([2.5 3],[Yp01 Yp02],dy);
        curve200 = polyfit(Mach2,CLs4y200,2);
        curve300 = polyfit(Mach2,CLs4y300,2);
        Yp01 = polyval(curve200,mach);
        Yp02 = polyval(curve300,mach);
        dCL1 = interp1([2 3],[Yp01 Yp02],dy);
        deltaCL = interp1([20 40],[dCL2 dCL1],sweep);
    elseif dy > 3 && dy <= 4
        curve300 = polyfit(Mach2,CLs2y300,2);
        curve400 = polyfit(Mach2,CLs2y400,2);
        Yp01 = polyval(curve300,mach);
        Yp02 = polyval(curve400,mach);
        dCL2 = interp1([3 4],[Yp01 Yp02],dy);
        curve300 = polyfit(Mach2,CLs4y300,2);
        curve400 = polyfit(Mach2,CLs4y400,2);
        Yp01 = polyval(curve300,mach);
        Yp02 = polyval(curve400,mach);
        dCL1 = interp1([3 4],[Yp01 Yp02],dy);
        deltaCL = interp1([20 40],[dCL2 dCL1],sweep);
    elseif dy > 4 && dy <= 4.5
        curve400 = polyfit(Mach2,CLs2y400,2);
        curve450 = polyfit(Mach2,CLs2y450,2);
        Yp01 = polyval(curve400,mach);
        Yp02 = polyval(curve450,mach);
        dCL2 = interp1([4 4.5],[Yp01 Yp02],dy);
        curve400 = polyfit(Mach2,CLs4y400,2);
        curve450 = polyfit(Mach2,CLs4y450,2);
        Yp01 = polyval(curve400,mach);
        Yp02 = polyval(curve450,mach);
        dCL1 = interp1([4 4.5],[Yp01 Yp02],dy);
        deltaCL = interp1([20 40],[dCL2 dCL1],sweep);
    else
        curve450 = polyfit(Mach2,CLs2y450,2);
        dCL2 = polyval(curve450,mach);
        curve450 = polyfit(Mach2,CLs4y450,2);
        dCL1 = polyval(curve450,mach);
        deltaCL = interp1([20 40],[dCL2 dCL1],sweep);
    end
elseif sweep > 40 && sweep <= 60
    if dy <= 2
        curve200 = polyfit(Mach2,CLs4y200,2);
        dCL1 = polyval(curve200,mach);
        curve200 = polyfit(Mach2,CLs6y200,2);
        dCL2 = polyval(curve200,mach);
        deltaCL = interp1([40 60],[dCL1 dCL2],sweep);
    elseif dy < 2.5
        curve200 = polyfit(Mach2,CLs4y200,2);
        curve300 = polyfit(Mach2,CLs4y300,2);
        Yp01 = polyval(curve200,mach);
        Yp02 = polyval(curve300,mach);
        dCL1 = interp1([2 3],[Yp01 Yp02],dy);
        dCL2 = 0;
        deltaCL = interp1([40 60],[dCL1 dCL2],sweep);
    elseif dy >= 2.5 && dy <= 3
        curve200 = polyfit(Mach2,CLs4y200,2);
        curve300 = polyfit(Mach2,CLs4y300,2);
        Yp01 = polyval(curve200,mach);
        Yp02 = polyval(curve300,mach);
        dCL1 = interp1([2 3],[Yp01 Yp02],dy);
        if mach < 0.5
            dCL2 = 0;
        else
            curve300 = polyfit(Mach3,CLs6y300,1);
            dCL2 = polyval(curve300,mach);
        end
        deltaCL = interp1([40 60],[dCL1 dCL2],sweep);
    elseif dy > 3 && dy <= 4
        curve300 = polyfit(Mach2,CLs4y300,2);
        curve400 = polyfit(Mach2,CLs4y400,2);
        Yp01 = polyval(curve300,mach);
        Yp02 = polyval(curve400,mach);
        dCL1 = interp1([3 4],[Yp01 Yp02],dy);
        if mach < 0.5
            Yp01 = 0;
        else
            curve300 = polyfit(Mach3,CLs6y300,1);
            Yp01 = polyval(curve300,mach);
        end
        if mach < 0.4
            Yp02 = 0;
        else
            curve400 = polyfit(Mach4,CLs6y400,2);
            Yp02 = polyval(curve400,mach);
        end
        dCL2 = interp1([3 4],[Yp01 Yp02],dy);
        deltaCL = interp1([40 60],[dCL1 dCL2],sweep);
    elseif dy > 4 && dy <= 4.5
        curve400 = polyfit(Mach2,CLs4y400,2);
        curve450 = polyfit(Mach2,CLs4y450,2);
        Yp01 = polyval(curve400,mach);
        Yp02 = polyval(curve450,mach);
        dCL1 = interp1([4 4.5],[Yp01 Yp02],dy);
        if mach < 0.4
            Yp01 = 0;
        else
            curve400 = polyfit(Mach4,CLs6y400,2);
            Yp01 = polyval(curve400,mach);
        end
        if mach < 0.35
            Yp02 = 0;
        else
            curve450 = polyfit(Mach4,CLs6y450,2);
            Yp02 = polyval(curve450,mach);
        end
        dCL2 = interp1([4 4.5],[Yp01 Yp02],dy);
        deltaCL = interp1([40 60],[dCL1 dCL2],sweep);
    else
        curve450 = polyfit(Mach2,CLs4y450,2);
        dCL1 = polyval(curve450,mach);
        if mach < 0.35
            dCL2 = 0;
        else
            curve450 = polyfit(Mach4,CLs6y450,2);
            dCL2 = polyval(curve450,mach);
        end
        deltaCL = interp1([40 60],[dCL1 dCL2],sweep);
    end
else
    if dy <= 2
        curve200 = polyfit(Mach2,CLs6y200,2);
        deltaCL = polyval(curve200,mach);
    elseif dy < 2.5
        deltaCL = 0;
    elseif dy >= 2.5 && dy <= 4
        if mach < 0.5
            Yp01 = 0;
        else
            curve300 = polyfit(Mach3,CLs6y300,1);
            Yp01 = polyval(curve300,mach);
        end
        if mach < 0.4
            Yp02 = 0;
        else
            curve400 = polyfit(Mach4,CLs6y400,2);
            Yp02 = polyval(curve400,mach);
        end
        deltaCL = interp1([3 4],[Yp01 Yp02],dy);
    elseif dy >= 4 && dy <= 4.5
        if mach < 0.4
            Yp01 = 0;
        else
            curve400 = polyfit(Mach4,CLs6y400,2);
            Yp01 = polyval(curve400,mach);
        end
        if mach < 0.35
            Yp02 = 0;
        else
            curve450 = polyfit(Mach4,CLs6y450,2);
            Yp02 = polyval(curve450,mach);
        end
        deltaCL = interp1([4 4.5],[Yp01 Yp02],dy);
    else
        if mach < 0.35
            deltaCL = 0;
        else
            curve450 = polyfit(Mach4,CLs6y450,2);
            deltaCL = polyval(curve450,mach);
        end
    end
end
