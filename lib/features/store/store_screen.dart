import 'package:flutter/material.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import 'sell_plan_screen.dart';

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  int _tab = 0;
  PlanView _view = PlanView.cards;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final selling = state.myPlans;
    final bought = state.purchasedPlans;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, contentTop(context), 16, 24),
      children: [
        TabHeader(
          kicker: 'BUY AND SELL',
          title: 'Plan market',
          trailing: [
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SellPlanScreen(),
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Sell a plan'),
            ),
          ],
        ),
        SubTabs(
          labels: const ['Browse', 'My plans'],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: _ViewSwitch(
            view: _view,
            onChanged: (v) => setState(() => _view = v),
          ),
        ),
        const SizedBox(height: 12),
        if (_tab == 0)
          _PlanList(plans: state.allPlans, view: _view)
        else ...[
          if (selling.isEmpty && bought.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Plans you buy or sell will show up here.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: AppColors.gray400),
              ),
            ),
          if (selling.isNotEmpty) ...[
            const SectionLabel('Selling'),
            const SizedBox(height: 8),
            _PlanList(plans: selling, view: _view),
          ],
          if (bought.isNotEmpty) ...[
            const SectionLabel('Purchased'),
            const SizedBox(height: 8),
            _PlanList(plans: bought, view: _view),
          ],
        ],
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});

  final Plan plan;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final seller = state.userById(plan.sellerId);
    final owned = state.owns(plan);
    final isMine = plan.sellerId == AppState.meId;
    final color = typeColor(context, plan.type);

    return NeoCard(
      accent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PlanCover(plan: plan, color: color),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Icon(plan.type.icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(plan.title, style: text.titleMedium)),
              Text(
                plan.priceLabel,
                style: mono(
                  size: 15,
                  weight: FontWeight.w700,
                  color: plan.priceUsd == 0 ? AppColors.emerald : AppColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            plan.description,
            style: text.bodyMedium?.copyWith(color: AppColors.gray300),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Pill(plan.type.label, color: color),
              const SizedBox(width: 6),
              Pill('${plan.weeks} wk'),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isMine ? 'by you' : 'by ${seller?.name ?? 'unknown'}',
                  overflow: TextOverflow.ellipsis,
                  style: mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppColors.gray400,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: isMine
                ? const Pill('YOUR PLAN', color: AppColors.amber)
                : owned
                    ? const Pill('OWNED', color: AppColors.emerald, icon: Icons.check)
                    : FilledButton(
                        onPressed: () {
                          state.buyPlan(plan);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                plan.priceUsd == 0
                                    ? 'Added to your plans'
                                    : 'Demo purchase: no payment taken',
                              ),
                            ),
                          );
                        },
                        child: Text(plan.priceUsd == 0 ? 'Get free' : 'Buy'),
                      ),
          ),
        ],
      ),
    );
  }
}

/// The plan's cover picture, or a colored banner when the seller added none.
class _PlanCover extends StatelessWidget {
  const _PlanCover({required this.plan, required this.color});

  final Plan plan;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final image = plan.image;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: image != null
              ? Image.memory(image, fit: BoxFit.cover, gaplessPlayback: true)
              : DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.35),
                        AppColors.container,
                      ],
                    ),
                  ),
                  child: Center(
                    child: Icon(plan.type.icon,
                        size: 44, color: color.withValues(alpha: 0.8)),
                  ),
                ),
        ),
      ),
    );
  }
}

/// How plans are laid out in the market.
enum PlanView {
  cards('Cards', Icons.view_agenda_outlined),
  list('List', Icons.view_list),
  grid('Grid', Icons.grid_view);

  const PlanView(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.view, required this.onChanged});

  final PlanView view;
  final ValueChanged<PlanView> onChanged;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final v in PlanView.values)
          IconButton(
            tooltip: '${v.label} view',
            isSelected: v == view,
            onPressed: () => onChanged(v),
            icon: Icon(v.icon,
                color: v == view ? primary : AppColors.gray400),
          ),
      ],
    );
  }
}

class _PlanList extends StatelessWidget {
  const _PlanList({required this.plans, required this.view});

  final List<Plan> plans;
  final PlanView view;

  @override
  Widget build(BuildContext context) {
    switch (view) {
      case PlanView.cards:
        return Column(
          children: [
            for (final p in plans) ...[
              _PlanCard(plan: p),
              const SizedBox(height: 12),
            ],
          ],
        );
      case PlanView.list:
        return Column(
          children: [
            for (final p in plans) ...[
              _PlanRow(plan: p),
              const SizedBox(height: 10),
            ],
          ],
        );
      case PlanView.grid:
        return LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 720 ? 3 : 2;
          const gap = 12.0;
          final w = (c.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final p in plans)
                SizedBox(width: w, child: _PlanTile(plan: p)),
            ],
          );
        });
    }
  }
}

void _openPlan(BuildContext context, Plan plan) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _PlanCard(plan: plan),
      ),
    ),
  );
}

/// Compact row: small cover, title, type and price.
class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.plan});

  final Plan plan;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final color = typeColor(context, plan.type);
    final owned = state.owns(plan);
    return NeoCard(
      radius: 16,
      padding: const EdgeInsets.all(10),
      onTap: () => _openPlan(context, plan),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            height: 54,
            child: _Cover(plan: plan, color: color, iconSize: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium),
                Text('${plan.type.label} - ${plan.weeks} wk',
                    style: mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.gray400)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(owned ? 'Owned' : plan.priceLabel,
              style: mono(
                size: 13,
                weight: FontWeight.w700,
                color: owned || plan.priceUsd == 0
                    ? AppColors.emerald
                    : AppColors.text,
              )),
        ],
      ),
    );
  }
}

/// Grid tile: cover on top, title and price below.
class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.plan});

  final Plan plan;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final color = typeColor(context, plan.type);
    final owned = state.owns(plan);
    return NeoCard(
      radius: 16,
      padding: const EdgeInsets.all(10),
      onTap: () => _openPlan(context, plan),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: _Cover(plan: plan, color: color, iconSize: 34),
          ),
          const SizedBox(height: 8),
          Text(plan.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text('${plan.type.label} - ${plan.weeks} wk',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.gray400)),
              ),
              Text(owned ? 'Owned' : plan.priceLabel,
                  style: mono(
                    size: 12,
                    weight: FontWeight.w700,
                    color: owned || plan.priceUsd == 0
                        ? AppColors.emerald
                        : AppColors.text,
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cover picture or colored placeholder, filling its parent.
class _Cover extends StatelessWidget {
  const _Cover({required this.plan, required this.color, required this.iconSize});

  final Plan plan;
  final Color color;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final image = plan.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: image != null
          ? Image.memory(image, fit: BoxFit.cover, gaplessPlayback: true)
          : DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.35), AppColors.container],
                ),
              ),
              child: Center(
                child: Icon(plan.type.icon,
                    size: iconSize, color: color.withValues(alpha: 0.8)),
              ),
            ),
    );
  }
}
