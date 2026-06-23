function ExportadorScopes()
    % Crear la ventana principal de la aplicación (ajustada en altura)
    figApp = uifigure('Name', 'Exportador de Scopes', 'Position', [100, 100, 380, 300]);

    % Campo: Ruta de guardado
    uilabel(figApp, 'Position', [20, 250, 120, 22], 'Text', 'Ruta de guardado:');
    pathField = uieditfield(figApp, 'text', 'Position', [130, 250, 190, 22], 'Value', pwd);
    uibutton(figApp, 'Position', [330, 250, 30, 22], 'Text', '...', ...
        'ButtonPushedFcn', @(btn,event) selectPath(pathField));

    % Campo: Nombre del archivo (Editable)
    uilabel(figApp, 'Position', [20, 210, 120, 22], 'Text', 'Nombre archivo:');
    nameField = uieditfield(figApp, 'text', 'Position', [130, 210, 230, 22], 'Value', 'pendiente_de_formato.png');

    % Campo: Tamaño de fuente
    uilabel(figApp, 'Position', [20, 170, 150, 22], 'Text', 'Tamaño de fuente base:');
    fontField = uieditfield(figApp, 'numeric', 'Position', [170, 170, 60, 22], 'Value', 14);

    % Botón: Formatear Figura y Sugerir Nombre
    uibutton(figApp, 'Position', [20, 110, 340, 30], 'Text', '1. Formatear y Sugerir Nombre', ...
        'ButtonPushedFcn', @(btn,event) formatCurrentFigure(fontField.Value, nameField));

    % Botón: Guardar PNG
    uibutton(figApp, 'Position', [20, 60, 340, 30], 'Text', '2. Guardar PNG', ...
        'ButtonPushedFcn', @(btn,event) saveFigure(pathField.Value, nameField.Value));

    % --- Funciones Auxiliares ---

    function selectPath(field)
        folder = uigetdir(field.Value, 'Seleccionar carpeta de guardado');
        if folder ~= 0
            field.Value = folder;
        end
    end

    function formatCurrentFigure(fontSize, nField)
        targetFig = gcf;
        if isempty(targetFig) || isequal(targetFig.Name, 'Exportador de Scopes')
            uialert(figApp, 'No hay ninguna figura de Scope abierta para formatear.', 'Error');
            return;
        end
        
        % Lógica de formateo de fuentes y títulos
        axs = findall(targetFig, 'Type', 'axes');
        for i = 1:length(axs)
            ax = axs(i);
            t = get(get(ax, 'Title'), 'String');
            if isempty(t)
                lines = findall(ax, 'Type', 'line');
                if ~isempty(lines)
                    t = get(lines(1), 'DisplayName');
                end
            end
            if ~isempty(t)
                title(ax, t);
            end
            ax.FontSize = fontSize;
            ax.Title.FontSize = fontSize * 1.2;
            ax.XLabel.FontSize = fontSize;
            ax.YLabel.FontSize = fontSize;
        end
        
        legs = findall(targetFig, 'Type', 'legend');
        set(legs, 'FontSize', fontSize);
        txts = findall(targetFig, 'Type', 'text');
        set(txts, 'FontSize', fontSize);

        % Obtener dinámicamente los nombres del modelo y del bloque seleccionado
        try
            modelName = bdroot;
            if isempty(modelName), modelName = 'Modelo'; end
        catch
            modelName = 'Modelo';
        end

        try
            blockName = get_param(gcb, 'Name');
            blockName = regexprep(blockName, '[\n\r/]', '_'); 
        catch
            blockName = 'Scope';
        end

        % Cargar el nombre sugerido en el cuadro de texto de la interfaz
        nField.Value = sprintf('%s_%s.png', modelName, blockName);
    end

    function saveFigure(savePath, fileName)
        targetFig = gcf;
        if isempty(targetFig) || isequal(targetFig.Name, 'Exportador de Scopes')
            uialert(figApp, 'No hay ninguna figura para guardar.', 'Error');
            return;
        end

        if isempty(fileName)
            uialert(figApp, 'El nombre del archivo no puede estar vacío.', 'Error');
            return;
        end

        % Validar que mantenga la extensión por si se borra manualmente
        if ~endsWith(fileName, '.png', 'IgnoreCase', true)
            fileName = [fileName, '.png'];
        end

        fullPath = fullfile(savePath, fileName);

        % Exportación utilizando el motor de renderizado OpenGL
        print(targetFig, fullPath, '-dpng', '-r300', '-opengl');
        uialert(figApp, sprintf('Imagen guardada exitosamente en:\n%s', fullPath), 'Guardado Exitoso');
    end
end