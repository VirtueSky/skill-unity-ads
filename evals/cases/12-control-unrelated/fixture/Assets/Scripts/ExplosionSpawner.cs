using UnityEngine;

public class ExplosionSpawner : MonoBehaviour
{
    [SerializeField] private ParticleSystem explosionPrefab;

    private void Update()
    {
        var enemies = FindObjectsOfType<Enemy>();
        foreach (var enemy in enemies)
        {
            if (enemy.IsDead && !enemy.Exploded)
            {
                var fx = Instantiate(explosionPrefab, enemy.transform.position, Quaternion.identity);
                fx.Play();
                Destroy(fx.gameObject, 3f);
                enemy.Exploded = true;
            }
        }
    }
}
