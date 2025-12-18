function handle = plotResults(obj,Start,Final,AVL,Constants,wing,equivalentWing)

    %% Plot Results          
    handle = obj.Controller.getFigure(31);
	set(handle,'position', [300, 100, 600, 600],'Name','Wing root refinement')
    title('Root Airfoil Design');
    
    %% Airfoils
    subplot(2,2,2);
    title('Airfoils');
    hold on;
    starterX = [flip(Start.Airfoil(:,1)); Start.Airfoil(:,1)];
    starterY = [flip(Start.Airfoil(:,2)); Start.Airfoil(:,3)];
    finalX = [flip(Final.Airfoil(:,1)); Final.Airfoil(:,1)];
    finalY = [flip(Final.Airfoil(:,2)); Final.Airfoil(:,3)];
    [finalX,finalY] = Geometry.rotate(finalX,finalY,zeros(size(finalY)),[0 0 -Final.incidence]);
    
    plot(starterX,starterY);          
    plot(finalX,finalY);
    axis equal
    axis([-0.05 1.05 -0.2 0.2])
    legend('Start','Final','Location','north')
    firstPartString = {'Incidence angle = '};
    string = strcat(firstPartString,sprintf('%5.2f',Final.incidence),' deg');
    text(0.5,-0.3,string,'HorizontalAlignment','center');
  
    %% Pressure distribution
    subplot(2,2,4);
    title('Pressure Distributions');
    hold on;
    axis([0 1 -1.5 0.5]);
    axis ij;
    ylabel('Pressure coefficient, Cp (~)');
    xlabel('Fraction of chord length, x/c (~)');

    plot([Start.Cp(:,1); flip(Start.Cp(:,1))], [Start.Cp(:,2); flip(Start.Cp(:,3))]);
    plot([Final.Cp(:,1); flip(Final.Cp(:,1))],[Final.Cp(:,2); flip(Final.Cp(:,3))]);
    plot([Constants.outboardCp(:,1); flip(Constants.outboardCp(:,1))],[Constants.outboardCp(:,2); flip(Constants.outboardCp(:,3))]);

    legend('Start','Final','Outboard')

    %% Planform
    subplot(2,2,1);
    title('Wing Planform');
    hold on;
    
    LEoutboard = wing.getPosOnLeadingEdge(Constants.outboardPosition);
    TEoutboard = wing.getPosOnTrailingEdge(Constants.outboardPosition);
    Points = [LEoutboard; TEoutboard];
    [X,Y,Z] = Geometry.translate(Points(:,1),Points(:,2),Points(:,3),-wing.Position);
    [OutboardX,OutboardY] = Geometry.rotate(X,Y,Z,-wing.Orientation);
    
    [X,Y,Z] = wing.outerPoints;
    [X,Y,Z] = Geometry.translate(X,Y,Z,-wing.Position);
    [X,Y]   = Geometry.rotate(X,Y,Z,-wing.Orientation);
    
    % True planform   
    Xmw = [X(1,:), fliplr(X(2,:)), X(1,1)];
    Ymw = [Y(1,:), fliplr(Y(2,:)), Y(1,1)];
    plot(Ymw,Xmw)
    % Equivalent wing
    Xew = [X(1,1), X(1,end), X(2,end), X(1,1)+equivalentWing.RootChord, X(1,1)];
    Yew = [Y(1,1), Y(1,end), Y(2,end), Y(2,1), Y(1,1)];
    plot(Yew,Xew,':')  
    % Outboard line
    plot(OutboardY,OutboardX);
    % QC sweep line
    Xsw = X(1,:)+diff(X)/4;
    Ysw = Y(1,:);
    plot(Ysw,Xsw,'--')
    legend('Real','Equivalent','Outboard','QC sweep','Location','southeast')
    axis equal
    axis([0 max(Yew) min(Xew) max(Xew)])
    xlabel('y (m)')
    ylabel('x (m)')

    %% Spanwise cl and clc
    subplot(2,2,3);
    title('Spanwise cl and cl-c');
    hold on;
    
    etas = AVL.y/(wing.Span/2);
    
    hAx = plotyy(etas,AVL.cl,etas,AVL.cl_c);
    plot(hAx(1),0,Constants.rootCl,'o');
    plot(hAx(1),Constants.outboardPosition,Constants.OutboardCl,'o');
    axis(hAx(1),[-0.05 1.05 0 max(AVL.cl)*1.1])
    axis(hAx(2),[-0.05 1.05 0 max(AVL.cl_c)*1.1])

    xlabel('Fraction of semi-span (~)');
    ylabel(hAx(1),'Lift coefficient, cl (~)')
    ylabel(hAx(2),'Chord product, cl c (m)')

end