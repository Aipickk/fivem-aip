-- Actions du menu F6 pour les livreurs de colis (script aip_livraison)

JobMenu.register('livreur', function()
    if GetResourceState('aip_livraison') ~= 'started' then return {} end
    local status = exports.aip_livraison:GetStatus()

    if not status then
        return {
            {
                title = locale('delivery_start'),
                description = locale('delivery_start_desc'),
                icon = 'truck-fast',
                onSelect = function() exports.aip_livraison:StartRound() end,
            },
        }
    end

    if status.loading then
        return {
            {
                title = locale('delivery_loading', status.loaded, status.total),
                description = locale('delivery_loading_desc'),
                icon = 'boxes-stacked',
                readOnly = true,
            },
            {
                title = locale('delivery_cancel'),
                description = locale('delivery_cancel_desc'),
                icon = 'xmark',
                onSelect = function() exports.aip_livraison:CancelRound() end,
            },
        }
    end

    return {
        {
            title = locale('delivery_status', status.current, status.total),
            description = locale('delivery_status_desc', status.earned),
            icon = 'box',
            readOnly = true,
        },
        {
            title = locale('delivery_route'),
            description = locale('delivery_route_desc'),
            icon = 'route',
            onSelect = function() exports.aip_livraison:ShowRoute() end,
        },
        {
            title = locale('delivery_cancel'),
            description = locale('delivery_cancel_desc'),
            icon = 'xmark',
            onSelect = function() exports.aip_livraison:CancelRound() end,
        },
    }
end)
