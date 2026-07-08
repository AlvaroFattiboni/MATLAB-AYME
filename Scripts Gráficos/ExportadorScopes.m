function ExportadorScopes()
    % Crear la ventana principal de la aplicación (ajustada en altura para el nuevo campo)
    figApp = uifigure('Name', 'Exportador de Scopes', 'Position', [100, 100, 380, 340]);

    % Campo: Ruta de guardado
    uilabel(figApp, 'Position', [20, 290, 120, 22], 'Text', 'Ruta de guardado:');
    pathField = uieditfield(figApp, 'text', 'Position', [130, 290, 190, 22], 'Value', pwd);
    uibutton(figApp, 'Position', [330, 290, 30, 22], 'Text', '...', ...
        'ButtonPushedFcn', @(btn,event) selectPath(pathField));

    % Campo: Nombre del archivo (Editable)
    uilabel(figApp, 'Position', [20, 250, 120, 22], 'Text', 'Nombre archivo:');
    nameField = uieditfield(figApp, 'text', 'Position', [130, 250, 230, 22], 'Value', 'pendiente_de_formato.png');

    % Campo: Tamaño de fuente
    uilabel(figApp, 'Position', [20, 210, 150, 22], 'Text', 'Tamaño de fuente base:');
    fontField = uieditfield(figApp, 'numeric', 'Position', [170, 210, 60, 22], 'Value', 14);

    % Campo: Caracteres a eliminar al final del título
    uilabel(figApp, 'Position', [20, 170, 180, 22], 'Text', 'Recortar caracteres fin título:');
    trimField = uieditfield(figApp, 'numeric', 'Position', [210, 170, 50, 22], 'Value', 0, 'RoundFractionalValues', 'on');

    % Botón: Formatear Figura y Sugerir Nombre
    uibutton(figApp, 'Position', [20, 110, 340, 30], 'Text', '1. Formatear y Sugerir Nombre', ...
        'ButtonPushedFcn', @(btn,event) formatCurrentFigure(fontField.Value, trimField.Value, nameField));

    % Botón: Guardar PNG
    uibutton(figApp, 'Position', [20, 50, 340, 30], 'Text', '2. Guardar PNG', ...
        'ButtonPushedFcn', @(btn,event) saveFigure(pathField.Value, nameField.Value));

    % --- Funciones Auxiliares ---

    function selectPath(field)
        folder = uigetdir(field.Value, 'Seleccionar carpeta de guardado');
        if folder ~= 0
            field.Value = folder;
        end
    end

    function formatCurrentFigure(fontSize, charsToRemove, nField)
        targetFig = gcf;
        if isempty(targetFig) || isequal(targetFig.Name, 'Exportador de Scopes')
            uialert(figApp, 'No hay ninguna figura de Scope abierta para formatear.', 'Error');
            return;
        end
        
        axs = findall(targetFig, 'Type', 'axes');
        for i = 1:length(axs)
            ax = axs(i);
            
            % Título
            t = get(get(ax, 'Title'), 'String');
            if isempty(t)
                lines = findall(ax, 'Type', 'line');
                if ~isempty(lines)
                    t = get(lines(1), 'DisplayName');
                end
            end
            
            % Procesar y recortar el título si contiene texto
            if ~isempty(t)
                tStr = string(t);
                if charsToRemove > 0 && strlength(tStr) > charsToRemove
                    tStr = extractBefore(tStr, strlength(tStr) - charsToRemove + 1);
                    t = char(tStr);
                end
                title(ax, t);
            end
            
            % Forzar consistencia de negrita en el título
            ax.Title.FontWeight = 'bold';
            
            % % Etiquetas de los ejes (forzar visibilidad y nombres genéricos)
            % textoX = strtrim(string(ax.XLabel.String));
            % if textoX == "" || contains(textoX, "Time", 'IgnoreCase', true)
            %     xlabel(ax, 'Eje X', 'Visible', 'on');
            % else
            %     ax.XLabel.Visible = 'on';
            % end
            
            textoY = strtrim(string(ax.YLabel.String));
            if textoY == ""
                ylabel(ax, 'Eje Y', 'Visible', 'on');
            else
                ax.YLabel.Visible = 'on';
            end
            
            % Aplicar tamaños de fuente
            ax.FontSize = fontSize;
            ax.Title.FontSize = fontSize * 1.2;
            ax.Title.Interpreter = 'tex';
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

        if ~endsWith(fileName, '.png', 'IgnoreCase', true)
            fileName = [fileName, '.png'];
        end

        fullPath = fullfile(savePath, fileName);

        print(targetFig, fullPath, '-dpng', '-r300', '-opengl');
        uialert(figApp, sprintf('Imagen guardada exitosamente en:\n%s', fullPath), 'Guardado Exitoso');
    end
end